# Cauda exata de M = min(S, S⁻¹) até o quantil 10%, para n além da força bruta.
# Uso: julia tail_scan.jl NMIN NMAX
include(joinpath(@__DIR__, "corner_dp.jl"))

function tail(n)
    f = unilateral(n)
    tot = factorial(big(n))
    F = cumsum(f)
    s_hi = findfirst(>=(tot ÷ 10), F) - 1       # F(s_hi) ≥ 10% ⇒ P(M ≤ s_hi) ≥ 10%
    C = corner(n, s_hi, s_hi)
    G = [sum(C[1:s+1, 1:s+1]) for s in 0:s_hi]   # G(s,s)
    cdf = [2F[s+1] - G[s+1] for s in 0:s_hi]     # #{M ≤ s}
    s_hi, cdf, tot
end

if abspath(PROGRAM_FILE) == @__FILE__
    nmin = parse(Int, ARGS[1]); nmax = parse(Int, ARGS[2])
    mkpath(joinpath(@__DIR__, "out"))
    for n in nmin:nmax
        GC.gc()
        t = @elapsed (s_hi, cdf, tot) = tail(n)
        mem = round(Sys.maxrss() / 2^30, digits = 2)
        println("n = $n  s_hi = $s_hi  tempo = $(round(t, digits=1)) s  maxrss = $mem GiB")
        for α in (0.10, 0.05, 0.01, 0.001)
            sc = findlast(c -> c <= α * tot, cdf)
            sc === nothing && (println("   α=$α: abaixo do mínimo"); continue)
            println("   α=$α: s* = $(sc-1), P(M ≤ s*) = $(Float64(cdf[sc] / tot))")
        end
        open(joinpath(@__DIR__, "out", "mintail_n$(n).tsv"), "w") do io
            for s in n-1:s_hi
                println(io, s, '\t', cdf[s+1])
            end
        end
    end
end
