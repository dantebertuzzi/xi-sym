# Confere corner_dp.jl contra a força bruta (out/joint_n*.tsv).
include(joinpath(@__DIR__, "corner_dp.jl"))

function load_joint(n)
    smax = div(n^2, 2)
    J = zeros(Int128, smax + 1, smax + 1)
    for ln in eachline(joinpath(@__DIR__, "out", "joint_n$(n).tsv"))
        s, t, c = parse.(Int, split(ln, '\t'))
        J[s+1, t+1] = c
    end
    J
end

brute_min_cdf(J, s) = sum(J[i, j] for i in axes(J, 1), j in axes(J, 2) if min(i, j) - 1 <= s)

# 1. Lei conjunta inteira, n = 2..10
for n in 2:10
    smax = div(n^2, 2)
    @assert corner(n, smax, smax) == load_joint(n) "lei conjunta difere em n=$n"
end
println("ok: lei conjunta inteira bate para n = 2..10")

# 2. Unilateral contra a marginal, n = 2..12
for n in 2:12
    @assert unilateral(n) == vec(sum(load_joint(n), dims = 2)) "unilateral difere em n=$n"
end
println("ok: lei unilateral bate para n = 2..12")

# 3. Cauda de M pela identidade 2F − G, n = 11..13, todos os s até o quantil ~10%
for n in 11:13
    J = load_joint(n)
    f = unilateral(n)
    tot = factorial(big(n))
    s = n - 1
    while brute_min_cdf(J, s) / tot <= 0.10
        @assert min_cdf(n, s, f) == brute_min_cdf(J, s) "cauda difere em n=$n, s=$s"
        s += 1
    end
    println("ok: P(M ≤ s) bate para n = $n, s = $(n-1)..$(s-1)")
end
