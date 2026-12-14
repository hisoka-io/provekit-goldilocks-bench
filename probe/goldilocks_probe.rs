//! Probe copied into `tooling/provekit-fixtures/tests/` of a ProveKit checkout by `scripts/run.sh`.
//! It prints the derived WHIR witness and blinding configurations per proof field and witness size,
//! and times prove and verify of a synthetic squaring chain per proof field, using only the public
//! fixture harness. Output lines start with `PGB` so `analysis/parse.py` can read them.

use {
    ark_std::rand::distributions::{Distribution, Standard},
    provekit_common::{Base, Ext, FieldHash, PublicInputs, WhirR1CSScheme, WitnessCommitmentMode},
    provekit_fixtures::{
        builders::squaring_chain,
        harness::{prove_setup, time_prove_core},
    },
    provekit_verifier::WhirR1CSVerifier,
    std::time::Instant,
};

fn sizes(var: &str, default: &[u32]) -> Vec<u32> {
    std::env::var(var).map_or_else(
        |_| default.to_vec(),
        |s| s.split(',').map(|x| x.trim().parse().expect("size list")).collect(),
    )
}

fn dump_config<P: FieldHash>(label: &str, nv: usize) {
    let witness = WhirR1CSScheme::<P>::new_witness_config_for_size(
        nv,
        whir::hash::SHA2,
        WitnessCommitmentMode::default(),
    )
    .expect("witness config");
    let valid = witness.validate().is_ok();
    let mut cs = Vec::new();
    let mut sc = Vec::new();
    if let Some(r) = witness.first_round() {
        cs.push(format!("{:.4}", f64::from(r.code_switch().analytic())));
        sc.push(format!("{:.4}", f64::from(r.sumcheck().analytic())));
    }
    for r in witness.tail_rounds() {
        cs.push(format!("{:.4}", f64::from(r.code_switch().analytic())));
        sc.push(format!("{:.4}", f64::from(r.sumcheck().analytic())));
    }
    let mut slots = Vec::new();
    if let Some(r) = witness.first_round() {
        let c = r.code_switch().config();
        slots.push(format!(
            "cs0:q={}:rate={:.6}:pow={:.4}:regime={:?}",
            c.source().in_domain_samples(),
            c.source().rate(),
            f64::from(c.pow().difficulty()),
            c.source().regime()
        ));
    }
    for (i, r) in witness.tail_rounds().iter().enumerate() {
        let c = r.code_switch().config();
        slots.push(format!(
            "cs{}:q={}:rate={:.6}:pow={:.4}:regime={:?}",
            i + 1,
            c.source().in_domain_samples(),
            c.source().rate(),
            f64::from(c.pow().difficulty()),
            c.source().regime()
        ));
    }
    let bc = witness.basecase_plan();
    println!("PGB slots field={label} nv={nv} {}", slots.join(" "));
    println!(
        "PGB config field={label} nv={nv} target={} valid={valid} rounds={} min_analytic={:.4} privacy={:.4} \
         code_switch=[{}] sumcheck=[{}] basecase_sumcheck={:.4} basecase_gamma={:.4}",
        witness.security().target_security_bits,
        witness.num_rounds(),
        f64::from(witness.analytic_bits()),
        f64::from(witness.privacy_error_bits()),
        cs.join(","),
        sc.join(","),
        f64::from(bc.sumcheck_analytic()),
        f64::from(bc.gamma_analytic()),
    );
    let blinding = WhirR1CSScheme::<P>::new_blinding_config_for_size(nv, whir::hash::SHA2);
    println!(
        "PGB blinding field={label} m0={nv} security_level={:.4}",
        blinding.security_level(blinding.initial_committer.num_vectors(), 1)
    );
}

fn time_one<P>(label: &str, log_size: u32, reps: u32)
where
    P: FieldHash,
    Standard: Distribution<Ext<P>> + Distribution<Base<P>>,
{
    P::register();
    for rep in 0..reps {
        let depth = (1usize << log_size) - 2;
        let (r1cs, w) = squaring_chain::<Base<P>>(2, depth);
        let public_inputs = PublicInputs::from_vec(vec![w[1]]);
        let inp = prove_setup::<P>(&r1cs, &w).expect("prove setup");
        let (prove_t, proof, scheme) = time_prove_core::<P>(inp, &public_inputs).expect("prove");
        let t = Instant::now();
        scheme.verify(&proof, &public_inputs, &r1cs).expect("verify");
        let verify_t = t.elapsed();
        println!(
            "PGB prove field={label} nv={log_size} rep={rep} prove_ms={:.3} verify_ms={:.3} narg={} hints={} total={}",
            prove_t.as_secs_f64() * 1000.0,
            verify_t.as_secs_f64() * 1000.0,
            proof.narg_string.len(),
            proof.hints.len(),
            proof.narg_string.len() + proof.hints.len(),
        );
    }
}

#[test]
#[ignore = "probe; run --release -- --ignored --nocapture"]
fn pgb_configs() {
    provekit_backend_goldilocks::register();
    provekit_backend_bn254::register();
    for nv in sizes("PGB_CONFIG_SIZES", &[14, 16, 18, 20]) {
        let nv = nv as usize;
        dump_config::<provekit_backend_goldilocks::GoldilocksField>("goldilocks-BF", nv);
        dump_config::<provekit_backend_goldilocks::GoldilocksEfField>("goldilocks-EF", nv);
        dump_config::<provekit_backend_bn254::Bn254Field>("bn254", nv);
    }
}

#[test]
#[ignore = "probe; run --release -- --ignored --nocapture"]
fn pgb_prove() {
    provekit_backend_goldilocks::register();
    provekit_backend_bn254::register();
    let reps: u32 = std::env::var("PGB_REPS").map_or(5, |s| s.parse().expect("PGB_REPS"));
    for s in sizes("PGB_PROVE_SIZES", &[14, 16, 18, 20]) {
        time_one::<provekit_backend_goldilocks::GoldilocksField>("goldilocks-BF", s, reps);
        time_one::<provekit_backend_goldilocks::GoldilocksEfField>("goldilocks-EF", s, reps);
        time_one::<provekit_backend_bn254::Bn254Field>("bn254", s, reps);
    }
}
