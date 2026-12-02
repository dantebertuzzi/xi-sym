# Fase 4: tabelas exatas de ξ_sym e erro das aproximações em uso.
# ξ_sym = 1 − 3M/(n²−1), M = min(S(π), S(π⁻¹)). Rejeita H₀ para M pequeno: p = P(M ≤ m_obs).
# Uso: julia phase4.jl
using Distributions, QuadGK, Printf

const OUT = joinpath(@__DIR__, "out")

# ---------- dados exatos ----------
function load_joint(n)
    smax = div(n^2, 2)
    J = zeros(Int128, smax + 1, smax + 1)
    for ln in eachline(joinpath(OUT, "joint_n$(n).tsv"))
        s, t, c = parse.(Int, split(ln, '\t'))
        J[s+1, t+1] = c
    end
    J
end

"cdf exata: Dict s => #{M ≤ s} (para s ≤ s_hi), total n!, e s_hi."
function exact_cdf(n)
    tot = factorial(big(n))
    f = joinpath(OUT, "joint_n$(n).tsv")
    if isfile(f)
        J = load_joint(n); k = size(J, 1)
        d = zeros(Int128, k)
        for s in 1:k, t in 1:k
            d[min(s, t)] += J[s, t]
        end
        c = cumsum(d)
        return Dict(s => big(c[s+1]) for s in 0:k-1), tot, k - 1
    end
    D = Dict{Int,BigInt}()
    for ln in eachline(joinpath(OUT, "mintail_n$(n).tsv"))
        s, c = split(ln, '\t'); D[parse(Int, s)] = parse(BigInt, c)
    end
    for s in 0:minimum(keys(D))-1; D[s] = 0; end
    D, tot, maximum(keys(D))
end

# ---------- 1. momentos exatos contra as fórmulas fechadas ----------
μS(n)   = (n^2 - 1) // 3
varS(n) = (n - 2) * (n + 1) * (4n - 7) // 90
covS(n) = (n - 1) * (n - 2) * (2n - 3) // (9n)

function check_moments()
    for n in 3:14
        J = load_joint(n); tot = sum(J)
        E1 = E2 = E11 = big(0) // 1
        for i in axes(J, 1), j in axes(J, 2)
            c = J[i, j]; c == 0 && continue
            s, t = i - 1, j - 1
            E1 += c * s; E2 += c * s^2; E11 += c * s * t
        end
        E1 //= tot; E2 //= tot; E11 //= tot
        @assert E1 == μS(n) "E[S] n=$n"
        @assert E2 - E1^2 == varS(n) "Var[S] n=$n: $(E2 - E1^2) vs $(varS(n))"
        @assert E11 - E1^2 == covS(n) "Cov n=$n"
    end
    println("ok: E[S] = (n²−1)/3, Var[S] = (n−2)(n+1)(4n−7)/90, Cov = (n−1)(n−2)(2n−3)/(9n) exatos para n = 3..14")
end

# ---------- 2. aproximações de P(M ≤ s) ----------
Φ(z) = cdf(Normal(), z)
φ(z) = pdf(Normal(), z)
"Φ₂(z, z; ρ) por quadratura."
Φ2(z, ρ) = quadgk(x -> φ(x) * Φ((z - ρ * x) / sqrt(1 - ρ^2)), -Inf, z; rtol = 1e-12)[1]

"Assintótica de Chatterjee: √n ξ ~ N(0, 2/5), as duas direções independentes."
function p_asym(n, s; cc = false)
    x = 1 - 3 * (s + (cc ? 0.5 : 0.0)) / (n^2 - 1)
    1 - Φ(x / sqrt(2 / (5n)))^2
end

"Zhang (amostra finita): (S, S⁻¹) normal bivariada com média, variância e covariância exatas (max ⇒ skew-normal)."
function p_zhang(n, s; cc = false)
    σ = sqrt(Float64(varS(n))); ρ = Float64(covS(n) / varS(n))
    z = (s + (cc ? 0.5 : 0.0) - Float64(μS(n))) / σ
    2Φ(z) - Φ2(z, ρ)
end

const METHODS = [
    ("assintótica",         (n, s) -> p_asym(n, s)),
    ("assintótica+cc",      (n, s) -> p_asym(n, s; cc = true)),
    ("Zhang skew-normal",   (n, s) -> p_zhang(n, s)),
    ("Zhang+cc",            (n, s) -> p_zhang(n, s; cc = true)),
]

# ---------- 3. tabelas ----------
function main()
    check_moments()
    ns = [n for n in 4:30 if isfile(joinpath(OUT, "joint_n$(n).tsv")) || isfile(joinpath(OUT, "mintail_n$(n).tsv"))]
    αs = (0.10, 0.05, 0.01, 0.001)

    crit = open(joinpath(OUT, "critical_values.md"), "w")
    println(crit, "# Valores críticos exatos de ξ_sym (rejeita se M ≤ s*, isto é, ξ_sym ≥ ξ*)\n")
    println(crit, "| n | α | s* | ξ* | nível efetivo P(M ≤ s*) | P(M ≤ s*+1) | s* (mid-p) | nível mid-p |")
    println(crit, "|---|---|---|---|---|---|---|---|")

    size = open(joinpath(OUT, "approx_size.md"), "w")
    println(size, "# Tamanho real dos testes aproximados (rejeita se p_aprox ≤ α), calculado pela lei exata\n")
    println(size, "| n | α | exato (máx. atingível ≤ α) | " * join(first.(METHODS), " | ") * " |")
    println(size, "|---|---|---|" * repeat("---|", length(METHODS)))

    err = open(joinpath(OUT, "approx_error.md"), "w")
    println(err, "# Erro máximo |p_aprox − p_exato| na cauda (p_exato ≤ 0,10)\n")
    println(err, "| n | " * join(first.(METHODS), " | ") * " |")
    println(err, "|---|" * repeat("---|", length(METHODS)))

    tsv = open(joinpath(OUT, "approx_size.tsv"), "w")
    println(tsv, "n\talpha\texact\t" * join(first.(METHODS), '\t'))

    for n in ns
        D, tot, s_hi = exact_cdf(n)
        P(s) = s < 0 ? 0.0 : Float64(D[s] / tot)
        mid(s) = (P(s - 1) + P(s)) / 2
        tail = [s for s in 0:s_hi if P(s) <= 0.10]
        # erro máximo
        errs = [maximum(abs(m[2](n, s) - P(s)) for s in tail if s >= n - 1; init = 0.0) for m in METHODS]
        println(err, "| $n | " * join([@sprintf("%.4f", e) for e in errs], " | ") * " |")
        for α in αs
            ok = [s for s in 0:s_hi if P(s) <= α]
            isempty(ok) && continue
            sc = maximum(ok)
            okm = [s for s in 0:s_hi if mid(s) <= α]
            smid = isempty(okm) ? missing : maximum(okm)
            ξc = 1 - 3sc / (n^2 - 1)
            @printf(crit, "| %d | %.3f | %d | %.4f | %.5f | %.5f | %s | %s |\n", n, α, sc, ξc, P(sc),
                    sc + 1 <= s_hi ? P(sc + 1) : NaN, smid === missing ? "–" : string(smid),
                    smid === missing ? "–" : @sprintf("%.5f", P(smid)))
            α >= 0.01 || continue
            row = String[]; vals = Float64[]
            for (_, pf) in METHODS
                sA = -1
                for s in 0:s_hi
                    pf(n, s) <= α && (sA = s)
                end
                # se o método rejeita além da cauda calculada, o tamanho real excede P(M ≤ s_hi)
                if sA == s_hi && pf(n, s_hi + 1) <= α
                    push!(row, @sprintf(">%.3f", P(s_hi))); push!(vals, NaN)
                else
                    v = sA < 0 ? 0.0 : P(sA)
                    push!(row, @sprintf("%.4f", v)); push!(vals, v)
                end
            end
            println(size, @sprintf("| %d | %.2f | %.4f | ", n, α, P(sc)) * join(row, " | ") * " |")
            println(tsv, "$n\t$α\t$(P(sc))\t" * join(vals, '\t'))
        end
    end
    close(crit); close(size); close(err); close(tsv)
    println("tabelas gravadas em out/: critical_values.md, approx_size.md, approx_error.md, approx_size.tsv")
end

main()
