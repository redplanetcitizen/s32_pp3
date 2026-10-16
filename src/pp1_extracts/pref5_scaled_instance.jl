# Estratto testuale da S32-PP1, commit b1260fb: src/pref5.jl righe 188-193 (scaled_instance), invariato.
# Provenienza e impronta del testo estratto: config/provenienza_S32PP1.toml.

"""Copy of the instance with every money level divided by `s` (coefficients are ratios and do not change)."""
scaled_instance(inst::PlanInstance, s) =
    PlanInstance(inst.kind, inst.label * "_scale_$(s)", inst.year, inst.products, inst.industries, inst.jstar, inst.components,
                 inst.B, inst.D, inst.chat ./ s, inst.fexo ./ s, inst.ell, inst.ubar, inst.C ./ s, inst.d, inst.kappa,
                 inst.m, inst.pi_, inst.xfix ./ s, inst.xcons ./ s,
                 ismissing(inst.H) ? missing : inst.H / s, inst.sbar, ismissing(inst.Best) ? missing : inst.Best / s, inst.provenance)
