using Distributions, QuadGK
# --- Zhang, Lemas 1 e 2 (transcritos do arXiv:2205.01769v3), em racionais exatos
function zhang_cov(n)
    A = sum(i*(i-1) + (n-i+2)*(n-i-1) for i in 1:n-1) // (2(n-2))
    B = sum((i+2)*(i-1) + (n-i-1)*(n-i) for i in 1:n-1) // (2(n-2))
    C = sum(n*(n-1)*(n+1) - 6(n-i)^2 - 6(i+1)*(i-1) for i in 1:n-1) // (3(n-2)*(n-3))
    -n + 9 // ((n+1)^2 * (n-1)^3) * (2(n-1)^2 + (n-2)*(A+B)^2 + (n-2)*(n-3)*C^2)
end
zhang_var(n) = n*(n-2)*(4n-7) // (10*(n+1)*(n-1)^2)
# --- minhas fórmulas para (S, S⁻¹), levadas à escala de √n ξ:  √n ξ = √n (1 − 3S/(n²−1))
my_var(n) = n * 9 // (n^2-1)^2 * ((n-2)*(n+1)*(4n-7) // 90)
my_cov(n) = n * 9 // (n^2-1)^2 * ((n-1)*(n-2)*(2n-3) // (9n))
okv = all(zhang_var(big(n)) == my_var(big(n)) for n in 2:200)
okc = all(zhang_cov(big(n)) == my_cov(big(n)) for n in 4:200)
println("Var: Lema 2 == minha fórmula, n = 2..200: ", okv)
println("Cov: Lema 1 == minha fórmula, n = 4..200: ", okc)
println("n=10: V = ", Float64(zhang_var(10)), "  Cov = ", Float64(zhang_cov(10)),
        "  shape = ", let ρ = Float64(zhang_cov(10)/zhang_var(10)); (1-ρ)/sqrt(1-ρ^2) end)

# --- p-valor: SN do artigo vs. minha normal bivariada (sem cc)
Φ(z) = cdf(Normal(), z); φ(z) = pdf(Normal(), z)
Φ2(z, ρ) = quadgk(x -> φ(x) * Φ((z - ρ*x)/sqrt(1-ρ^2)), -Inf, z; rtol=1e-12)[1]
function p_mine(n, s)
    μ = (n^2-1)/3; v = (n-2)*(n+1)*(4n-7)/90; c = (n-1)*(n-2)*(2n-3)/(9n); ρ = c/v
    z = (s - μ)/sqrt(v); 2Φ(z) - Φ2(z, ρ)
end
function p_sn(n, s)                     # P(√n ξ_sym ≥ √n x), x = 1 − 3s/(n²−1)
    V = Float64(zhang_var(n)); ρ = Float64(zhang_cov(n)/zhang_var(n))
    α = (1-ρ)/sqrt(1-ρ^2)
    x = sqrt(n) * (1 - 3s/(n^2-1))
    ω = sqrt(V)                        # densidade SN(0, ω², α): (2/ω) φ(t) Φ(α t), t = u/ω
    quadgk(u -> 2/ω * φ(u/ω) * Φ(α*u/ω), x, Inf; rtol=1e-12)[1]
end
maxd = maximum(abs(p_mine(n, s) - p_sn(n, s)) for n in 6:25 for s in n-1:div(n^2,2))
println("máx |p_minha − p_SN de Zhang| em n = 6..25, todos os s: ", maxd)
