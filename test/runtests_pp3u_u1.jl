# Prove della fase U1 della linea S32-PP3-U, senza ottimizzazioni: u(s) (par. 2), tavole di J° per s, identita delle tavole F2 a
# s = 0 (C2) e s = 1 (C3) e delle istanze assemblate (par. 4), manifest. Eseguibile da solo:
#   julia --project=. test/runtests_pp3u_u1.jl

using Test
using TOML
using S32PP2
using S32PP2: read_csv_dicts, sha256_file, u_share, j0_capacity, kappa_d_pair, pp3u_label, pp3u_config_id, pp3u_cfg3, reldiff, REPO_ROOT

const ROOTU = REPO_ROOT
const CU = TOML.parsefile(joinpath(ROOTU, "config", "pp3u", "u.toml"))

@testset "S32-PP3-U U1" begin

@testset "Contratto e approvazione U0" begin
    a = TOML.parsefile(joinpath(ROOTU, "receipts", "PP3U", "U0", "approvazione_U0.toml"))
    @test sha256_file(joinpath(ROOTU, "contract", "S32_PP3_U_Contratto.md")) == a["contract_sha256"]
    @test CU["meta"]["base_commit"] == "ef89bf88747a3152cb1b3da86fa3f6086f89ef0c"
end

@testset "u(s), par. 2" begin
    for uG in (0.70, 0.7612345, 0.79, 1.0)
        @test u_share(0.0, uG) === 1.0                        # s = 0: u = 1 esattamente (C2)
        @test abs(u_share(1.0, uG) - uG) <= eps(1.0)         # s = 1: u = u_G17 (C3)
        @test all(diff([u_share(s, uG) for s in 0:0.1:1]) .<= 0)
    end
    c = j0_capacity(100.0, 0.8, 1.02); @test c.Cserv == 125.0 && c.Crif == 125.0 * 1.02
    k, d = kappa_d_pair(300.0, 30.0, 150.0, 140.0); @test k == 2.0 && d == 1 - (150.0 - 15.0) / 140.0
    @test reldiff(NaN, NaN) == 0 && reldiff(1.0, NaN) == Inf && reldiff(0.0, 0.0) == 0
end

@testset "Configurazione" begin
    grid = Float64.(CU["grid"]["s"])
    @test grid == [k / 10 for k in 0:10] && allunique(pp3u_label.(grid)) && pp3u_label(0.3) == "s0.3" && pp3u_config_id(1.0) == "U_s1.0"
    f2 = TOML.parsefile(joinpath(ROOTU, "config", "pp3", "f2.toml"))["variants"]
    @test f2["names"] == ["prudente", "ampia"] && f2["s"] == [0.0, 1.0] && f2["terminal"] == Dict("C2" => "prudente", "C3" => "ampia")
    cfg3 = TOML.parsefile(joinpath(ROOTU, "config", "pp3", "f3.toml")); cU = pp3u_cfg3(cfg3, CU)
    C2 = only(x for x in cfg3["configuration"] if x["id"] == "C2"); C3 = only(x for x in cfg3["configuration"] if x["id"] == "C3")
    for s in grid
        c = only(x for x in cU["configuration"] if x["id"] == pp3u_config_id(s))
        @test all(k -> c[k] == C2[k] == C3[k], ("W", "l3", "pairs")) && c["fexo"] == C2["fexo"] && c["j0"] == pp3u_label(s)
    end
    @test length(cU["configuration"]) == length(cfg3["configuration"]) + length(grid)
end

@testset "Manifest e identita (par. 4)" begin
    rdir = joinpath(ROOTU, CU["paths"]["receipt"]); out = joinpath(ROOTU, CU["paths"]["out"])
    m = TOML.parsefile(joinpath(rdir, "manifest_U1.toml"))
    @test m["optimizations"] == 0 && all(o -> sha256_file(joinpath(ROOTU, o["path"])) == o["sha256"], m["outputs"])
    @test Set(basename(o["path"]) for o in m["outputs"]) == Set(readdir(out))
    idf = read_csv_dicts(joinpath(out, "identita_F2.csv"))
    @test length(idf) == 12 && all(r -> r["passed"] == "true" && parse(Float64, r["max_relative_difference"]) <= 1e-12, idf)
    @test all(r -> r["rows_U"] == r["rows_PP3"], idf)
    idi = read_csv_dicts(joinpath(rdir, "identita_istanze.csv"))
    @test !isempty(idi) && all(r -> r["passed"] == "true", idi)
    @test Set(r["origin"] for r in idi) == Set(string.(2014:2018)) && Set(r["s"] for r in idi) == Set(["0", "1"])
end

@testset "Tavole di J° per s" begin
    out = joinpath(ROOTU, CU["paths"]["out"]); rd(f) = read_csv_dicts(joinpath(out, f)); num(x) = parse(Float64, x)
    grid = Float64.(CU["grid"]["s"]); labs = pp3u_label.(grid); O = 2014:2018
    cap = rd("capacita_J0.csv"); kd = rd("kappa_d_J0.csv"); tp = rd("terminale_parti.csv")
    @test length(cap) == length(O) * length(grid) * 21 && length(kd) == length(cap)
    @test length(tp) == length(O) * 2 * length(grid) * (2 * 32 + 32 * 32)
    @test isempty(rd("schede_aperte.csv")) && all(r -> r["domain"] == "in_dominio", kd)
    for r in kd
        k = num(r["kappa"]); d = num(r["d"]); @test isfinite(k) && k > 0 && 0 <= d < 1
    end
    groups20 = unique(r["s32"] for r in cap if r["s32"] != "UTL"); @test length(groups20) == 20
    for tau in O, g in groups20      # meccanica di u: capacita crescente in s (x/u), nessuna lettura su lambda
        c = [num(only(r["C_reference_tau_plus_1"] for r in cap if r["origin"] == string(tau) && r["variant"] == l && r["s32"] == g)) for l in labs]
        @test all(diff(c) .>= 0)
    end
    for tau in O    # UTL fuori dalla linea: uguale per ogni s
        @test length(unique((r["C_reference_tau_plus_1"], r["C_in_service_tau"]) for r in cap if r["origin"] == string(tau) && r["s32"] == "UTL")) == 1
    end
    jstar = ["MIN", "MET", "FAB", "MAC", "ELC", "ELT", "MOT", "OTR", "NMM", "CHE", "PLR"]
    gks = [r for r in tp if r["part"] == "G_k" && r["capacity_sector_k"] in jstar && r["origin"] == "2016" && r["W"] == "2"]
    @test all(k -> length(unique(r["value"] for r in gks if r["capacity_sector_k"] == k && r["s32"] == "AGR")) == 1, jstar)
    @test all(r -> r["source"] == "F2_PP3", gks)
    @test all(r -> r["source"] == "ricalcolato_per_s", (r for r in tp if r["part"] == "G_k" && !(r["capacity_sector_k"] in jstar) && !(r["capacity_sector_k"] in ("GOV", "HSG"))))
end

end
