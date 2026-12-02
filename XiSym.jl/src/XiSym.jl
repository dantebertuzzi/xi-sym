"""
    XiSym

Teste de independência pelo ξ de Chatterjee simetrizado, com p-valor **exato** para amostras
pequenas.

Sem empates, ordene os pares por `x` e seja `π` a permutação dos postos de `y`. Então
`ξₙ(X,Y) = 1 − 3S(π)/(n²−1)`, `ξₙ(Y,X) = 1 − 3S(π⁻¹)/(n²−1)`, com
`S(π) = Σ |π(i+1) − π(i)|`, e `ξ_sym = max(ξₙ(X,Y), ξₙ(Y,X)) = 1 − 3M/(n²−1)` com
`M = min(S(π), S(π⁻¹))`. Sob independência, `π` é uniforme em `Sₙ` e o p-valor é `P(M ≤ m_obs)`.

As tabelas em `data/` vêm de enumeração completa (n ≤ 15) e da DP de cauda (n ≥ 16).
"""
module XiSym

using Distributions: Normal, cdf, pdf
using QuadGK: quadgk

export xisym, xisym_pvalue, pvalue_M, critical_value, exact_range

# ---------------------------------------------------------------- tabelas exatas
struct ExactTable
    s::Vector{Int}          # valores de M, consecutivos a partir de n−1
    c::Vector{BigInt}       # #{M ≤ s}
    total::BigInt           # n!
    complete::Bool          # lei inteira (true) ou só a cauda inferior (false)
end

const TABLES = Dict{Int,ExactTable}()

function __init__()
    dir = joinpath(@__DIR__, "..", "data")
    for f in readdir(dir)
        m = match(r"^cdf_n(\d+)\.tsv$", f)
        m === nothing && continue
        n = parse(Int, m[1])
        s = Int[]; c = BigInt[]; complete = false
        for ln in eachline(joinpath(dir, f))
            if startswith(ln, "#")
                complete = occursin("completo", ln); continue
            end
            a, b = split(ln, '\t')
            push!(s, parse(Int, a)); push!(c, parse(BigInt, b))
        end
        TABLES[n] = ExactTable(s, c, factorial(big(n)), complete)
    end
end

"""
    exact_range(n) -> Union{Nothing, Tuple{Int,Int,Bool}}

Faixa `(s_min, s_max, completa)` de valores de `M` com p-valor exato tabelado para `n`.
"""
function exact_range(n::Integer)
    t = get(TABLES, n, nothing)
    t === nothing ? nothing : (first(t.s), last(t.s), t.complete)
end

# ---------------------------------------------------------------- estatística
"""
    xisym(x, y) -> (; xi_xy, xi_yx, xi_sym, S, Sinv, M, n)

Calcula as duas direções do ξ de Chatterjee e a versão simetrizada. Exige dados sem empates.
"""
function xisym(x::AbstractVector{<:Real}, y::AbstractVector{<:Real})
    n = length(x)
    length(y) == n || throw(DimensionMismatch("x e y precisam ter o mesmo tamanho"))
    n >= 2 || throw(ArgumentError("é preciso n ≥ 2"))
    (allunique(x) && allunique(y)) ||
        throw(ArgumentError("dados com empates: as tabelas exatas supõem marginais contínuas"))
    ox = sortperm(x)
    ry = invperm(sortperm(y))            # postos de y
    π = ry[ox]                           # posto de y na ordem de x
    πinv = invperm(π)
    S = sum(abs(π[i+1] - π[i]) for i in 1:n-1)
    Sinv = sum(abs(πinv[i+1] - πinv[i]) for i in 1:n-1)
    M = min(S, Sinv)
    k = n^2 - 1
    (; xi_xy = 1 - 3S / k, xi_yx = 1 - 3Sinv / k, xi_sym = 1 - 3M / k, S, Sinv, M, n)
end

# ---------------------------------------------------------------- aproximação
Φ(z) = cdf(Normal(), z)
φ(z) = pdf(Normal(), z)
Φ2(z, ρ) = quadgk(x -> φ(x) * Φ((z - ρ * x) / sqrt(1 - ρ^2)), -Inf, z; rtol = 1e-10)[1]

"""
    pvalue_approx(n, m)

`P(M ≤ m)` pela normal bivariada de `(S, S⁻¹)` com média, variância e covariância exatas
(abordagem de amostra finita de Zhang) **com correção de continuidade**. Na comparação com a lei
exata (n ≤ 19), o erro máximo na cauda foi de 0,0010–0,0024 para n ≥ 12, e o teste excedeu o
nível nominal só uma vez (5,05% a 5% em n = 19). Trate como limítrofe um p-valor a ~0,003 de α.
"""
function pvalue_approx(n::Integer, m::Integer)
    μ = (n^2 - 1) / 3
    v = (n - 2) * (n + 1) * (4n - 7) / 90
    c = (n - 1) * (n - 2) * (2n - 3) / (9n)
    ρ = c / v
    z = (m + 0.5 - μ) / sqrt(v)
    clamp(2Φ(z) - Φ2(z, ρ), 0.0, 1.0)
end

# ---------------------------------------------------------------- p-valor
"""
    pvalue_M(n, m) -> (; pvalue, method)

`P(M ≤ m)` sob independência. `method` é `:exact` quando há tabela exata para esse `(n, m)`,
e `:approx` caso contrário. O valor exato é devolvido como `Rational{BigInt}` convertido para
`Float64`; use `pvalue_M_exact` para a fração exata.
"""
function pvalue_M(n::Integer, m::Integer)
    r = pvalue_M_exact(n, m)
    r === nothing ? (; pvalue = pvalue_approx(n, m), method = :approx) :
                    (; pvalue = Float64(r), method = :exact)
end

"`P(M ≤ m)` como fração exata, ou `nothing` se `(n, m)` está fora das tabelas."
function pvalue_M_exact(n::Integer, m::Integer)
    t = get(TABLES, n, nothing)
    t === nothing && return nothing
    m < first(t.s) && return 0 // 1
    if m > last(t.s)
        return t.complete ? 1 // 1 : nothing
    end
    t.c[m-first(t.s)+1] // t.total
end

"""
    xisym_pvalue(x, y) -> (; xi_sym, xi_xy, xi_yx, M, n, pvalue, method)

Teste de independência pelo ξ simetrizado (unilateral: rejeita para `ξ_sym` grande).
"""
function xisym_pvalue(x::AbstractVector{<:Real}, y::AbstractVector{<:Real})
    r = xisym(x, y)
    p = pvalue_M(r.n, r.M)
    (; r.xi_sym, r.xi_xy, r.xi_yx, r.M, r.n, p.pvalue, p.method)
end

"""
    critical_value(n, α) -> (; s, xi, level)

Maior `s` com `P(M ≤ s) ≤ α` e o `ξ*` correspondente (rejeita se `ξ_sym ≥ ξ*`). `level` é o
nível efetivo exato. Só para `n` com tabela exata que cubra `α`.
"""
function critical_value(n::Integer, α::Real)
    t = get(TABLES, n, nothing)
    t === nothing && throw(ArgumentError("sem tabela exata para n = $n"))
    lv = t.c ./ t.total
    last(lv) > α || t.complete || throw(ArgumentError("tabela de n = $n não cobre α = $α"))
    i = findlast(<=(α), lv)
    i === nothing && return (; s = missing, xi = missing, level = 0.0)
    s = t.s[i]
    (; s, xi = 1 - 3s / (n^2 - 1), level = Float64(lv[i]))
end

end # module
