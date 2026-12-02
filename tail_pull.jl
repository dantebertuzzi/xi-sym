# Cauda exata de M = min(S, S⁻¹) até ~10%, com a DP pull (memória compacta, paralela).
# Uso: julia -t auto tail_pull.jl NMIN NMAX
include(joinpath(@__DIR__, "corner_pull.jl"))

function tail_pull(n; target = 0.10)
    tot = factorial(big(n))
    μ = (n^2 - 1) / 3
    σ = (n^2 - 1) / 3 * sqrt(2 / (5n))          # aproximação de Chatterjee, só p/ chute
    t0 = ceil(Int, μ - 0.5σ)
    f = unilateral_trunc(n, t0)
    F = cumsum(f)
    while F[end] < target * tot                  # chute curto: amplia
        t0 += ceil(Int, 0.3σ); f = unilateral_trunc(n, t0); F = cumsum(f)
    end
    s_hi = findfirst(>=(target * tot), F) - 1
    Cm = corner_pull(n, s_hi, s_hi)
    G = cumsum(cumsum(Cm, dims = 1), dims = 2)
    cdf = [2F[s+1] - G[s+1, s+1] for s in 0:s_hi]
    s_hi, cdf, tot
end

if abspath(PROGRAM_FILE) == @__FILE__
    nmin = parse(Int, ARGS[1]); nmax = parse(Int, ARGS[2])
    for n in nmin:nmax
        GC.gc()
        t = @elapsed (s_hi, cdf, tot) = tail_pull(n)
        println("n = $n  s_hi = $s_hi  tempo = $(round(t, digits=1)) s  maxrss = $(round(Sys.maxrss()/2^30, digits=2)) GiB")
        for α in (0.10, 0.05, 0.01, 0.001)
            sc = findlast(c -> c <= α * tot, cdf)
            println("   α=$α: s* = $(sc-1), P(M ≤ s*) = $(Float64(cdf[sc] / tot))")
        end
        open(joinpath(@__DIR__, "out", "mintail_n$(n).tsv"), "w") do io
            for s in n-1:s_hi; println(io, s, '\t', cdf[s+1]); end
        end
        flush(stdout)
    end
end
