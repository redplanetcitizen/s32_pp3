# Additional check of F3 asked with the approval of F3 (17 ottobre 2026), without any solve: the hand solutions of the toy
# recomputed with the same epsilon of every level (par. 5), each level anchored to the optima already obtained for the
# previous levels, against the registered toy results. Criterion: |hand - result| <= 1e-9 x max(1, |result|).
# Closed forms per case from the derivations in config/f3_toy.toml, with the anchors a = z - eps(z).

eps_lex(z) = max(1e-9, 1e-7 * abs(z))

"""Hand values with epsilon by case: Dict(item => value), item = "L1".."L4" or (quantity, year)."""
function toy_eps_hand(id, z, Copen)
    a(l) = z[l] - eps_lex(z[l]); h = Dict{Any,Float64}()
    if id == "T1_ferma"
        h["L1"] = (0.95 * 4.5 - 0.5) / 4; h["L2"] = h["L1"]
        c = 4 * max(a("L1"), a("L2")); h["L3"] = (75.5 - 20c) / 10
        A = (4 - c) / 0.05; r1 = (A - 4.5) / 10; r2 = (9 - 5a("L1")) / (5z["L1"]); h["L4"] = (r1 + r2) / 2
        h[("A", 1)] = A; h[("F", 1)] = 10 - A; h[("J", 1)] = 0; h[("Cn", 1)] = 9; h[("c", 1)] = c; h[("hours", 0)] = 4.5
    elseif id == "T2_dismissione"
        h["L1"] = 4.5 / (4 + 5 / 9); h["L2"] = (4.5 - 5a("L1") / 9) / 4
        c = 4 * max(a("L1"), a("L2")); A = max(5a("L1"), c) / 0.9; h["L3"] = c + 0.1A
        h[("A", 1)] = A; h[("F", 1)] = 10 - A; h[("J", 1)] = 0; h[("Cn", 1)] = 0.9A; h[("c", 1)] = c; h[("hours", 0)] = c + 0.1A
    elseif id == "T3_catena_ferma"
        C = Copen; h["L1"] = 1; h["L2"] = 1
        c = 8 * max(a("L1"), a("L2")); h["L3"] = (0.9C - c) / C
        a3 = a("L3"); J = 0.9C - c - C * a3; h["L4"] = (a3 + (0.9C + J - 5a("L1")) / (5z["L1"])) / 2
        h[("A", 1)] = C; h[("F", 1)] = 0; h[("J", 1)] = J; h[("Cn", 1)] = 0.9C + J; h[("c", 1)] = c; h[("hours", 0)] = c + J + 0.1C
    elseif id == "T4_catena_dismissione"
        C = Copen; h["L1"] = 0.9C / 8; h["L2"] = h["L1"]
        c = 8 * max(a("L1"), a("L2")); h["L3"] = c / 0.9
        h[("A", 1)] = c / 0.9; h[("F", 1)] = C - c / 0.9; h[("J", 1)] = 0; h[("Cn", 1)] = c; h[("c", 1)] = c; h[("hours", 0)] = c / 0.9
    elseif id == "T5_margine_minimo"
        h["L1"] = 1; h["L2"] = 1
        c = 7 * max(a("L1"), a("L2")); h["L3"] = (7.4 - c) / 8
        a3 = a("L3"); m = c - 5.4 + 6a3; q = c + 0.6 - m
        h["L4"] = ((2 - m) / 2 + 0.5 * (q - m) / 5 + (6 - q) / 6 + (5.4 - 5a("L1")) / (5z["L1"])) / 4
        h[("A", 1)] = 6; h[("F", 1)] = 0; h[("J", 1)] = 0; h[("Cn", 1)] = 5.4; h[("c", 1)] = c; h[("hours", 0)] = q; h[("m", 1)] = m
    elseif id == "T6_finestra_2"
        h["L1"] = (0.95 * 4.5 - 0.5) / 4; h["L2"] = h["L1"] + 1
        c1 = 4a("L1"); h["L3"] = (75.5 - 20c1) / 10
        a3 = a("L3"); A1 = (4 - c1) / 0.05; r11 = (A1 - 4.5) / 10
        c2 = 8 * max(a("L1"), a("L2") - c1 / 4); J2 = 8.1 - c2 - 10a3; Cn2 = 8.1 + J2
        h["L4"] = ((r11 + a3) / 2 + (Cn2 - 5a("L1")) / (5z["L1"])) / 2
        h[("A", 1)] = A1; h[("F", 1)] = 10 - A1; h[("J", 1)] = 0; h[("Cn", 1)] = 9; h[("c", 1)] = c1
        h[("A", 2)] = 9; h[("F", 2)] = 0; h[("J", 2)] = J2; h[("Cn", 2)] = Cn2; h[("c", 2)] = c2; h[("hours", 0)] = 4.5 + 9 - 10a3
    elseif id == "T6b_catena_finestra_2"
        C = Copen; h["L1"] = 1; h["L2"] = 2
        c = 8 * max(a("L1"), a("L2") / 2); J1s = 0.09C / 1.9; h["L3"] = (0.9C - c - J1s) / C
        a3 = a("L3"); J1 = 0.9C - c - C * a3; C2 = 0.9C + J1; J2 = 0.9C2 - c - C * a3
        h["L4"] = a3 / 2 + (0.9C2 + J2 - 5a("L1")) / (5z["L1"]) / 2
        h[("A", 1)] = C; h[("F", 1)] = 0; h[("J", 1)] = J1; h[("Cn", 1)] = C2; h[("c", 1)] = c
        h[("A", 2)] = C2; h[("F", 2)] = 0; h[("J", 2)] = J2; h[("Cn", 2)] = 0.9C2 + J2; h[("c", 2)] = c
        # Multiple optima of J1 at L4: the upper end is the row r1 = a3; the lower end is J2 = 0 with r2 = a3, unless the
        # anchor of L4 binds first (slope of the L4 objective along r2 = a3: -1/(4C) + 1.8/(10 z1)).
        dO = -1 / (4C) + 1.8 / (10z["L1"])
        h[("J_min", 1)] = max((c + C * a3) / 0.9 - 0.9C, J1 - eps_lex(z["L4"]) / dO); h[("J_max", 1)] = J1
    elseif id == "T7_riattivazione"
        h["L1"] = (9 - 0.9 - 0.495) / 8; h["L2"] = h["L1"]
        c = 8 * max(a("L1"), a("L2")); h["L3"] = (7.605 - c) / 9
        a3 = a("L3"); J = 7.605 - c - 9a3; h["L4"] = (a3 + (8.1 + J - 5a("L1")) / (5z["L1"])) / 2
        h[("A", 1)] = 9; h[("F", 1)] = 0; h[("J", 1)] = J; h[("Cn", 1)] = 8.1 + J; h[("c", 1)] = c
    end
    return h
end

"""Rows [case, item, year, hand_with_epsilon, result, difference, relative difference (floor 1), passes 1e-9]."""
function toy_eps_check(repo)
    toy(f) = read_csv_dicts(joinpath(repo, "data", "toy", "f3", f)); num(s) = parse(Float64, s)
    lv = toy("toy_levels.csv"); pl = toy("toy_plans.csv"); oc = Dict(r["case"] => r for r in toy("toy_outcomes.csv"))
    mo = toy("toy_multiple_optima.csv"); rows = Vector{Vector{Any}}()
    add(id, item, yr, hv, ov) = (d = hv - ov; push!(rows, Any[id, item, yr, hv, ov, d, abs(d) / max(1.0, abs(ov)), abs(d) <= 1e-9 * max(1.0, abs(ov))]))
    for id in unique(r["case"] for r in lv)
        z = Dict(r["level"] => num(r["objective"]) for r in lv if r["case"] == id && r["objective"] != "")
        isempty(z) && continue
        h = toy_eps_hand(id, z, num(oc[id]["opening_capacity"]))
        for l in ("L1", "L2", "L3", "L4"); haskey(z, l) && add(id, l, "", h[l], z[l]); end
        for r in pl
            r["case"] == id || continue
            yr = r["year"] == "" ? 0 : parse(Int, r["year"])
            add(id, r["quantity"], r["year"], h[(r["quantity"], yr)], num(r["value"]))
        end
        for r in mo
            r["case"] == id || continue
            add(id, "J_min", 1, h[("J_min", 1)], num(r["J_min"])); add(id, "J_max", 1, h[("J_max", 1)], num(r["J_max"]))
        end
    end
    return rows
end
const EPS_HEADER = ["case", "item", "year", "hand_with_epsilon", "result", "difference", "relative_difference_floor_1", "passes_1e-9"]
