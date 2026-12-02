# Gera, a partir dos dados em ../out/:
#   - tab_crit_rows.tex  (Tabela 1) e as linhas de dados de tab_crit_full.tex (apêndice), em
#     aritmética racional exata sobre joint_n*/mintail_n*;
#   - tab_size_rows.tex  (Tabela 2) a partir de out/approx_size.tsv (gerado por phase4.jl);
#   - as faixas citadas no texto da Seção de resultados (impressas no fim, para conferência).
# Convenção única: todo nível/tamanho é TRUNCADO em quatro casas; ξ* é truncado para baixo.
#
# Fontes: n ≤ 15 → out/joint_n*.tsv (s, t, contagem);
#         16 ≤ n ≤ 19 → out/mintail_n*.tsv (m, contagem acumulada #{M ≤ m}).
# Implementação independente de phase4.jl (lê os mesmos dados, não o código).
# Regra: s* = maior s com P(M ≤ s) ≤ α; ξ* = 1 − 3s*/(n²−1).
#
# Uso: julia paper/make_tab_crit.jl

const OUT = joinpath(@__DIR__, "..", "out")

"Lei (cauda inferior) de M como Dict m => contagem."
function minlaw(n)
    law = Dict{Int,BigInt}()
    j = joinpath(OUT, "joint_n$n.tsv")
    if isfile(j)
        for l in eachline(j)
            s, t, c = split(l, '\t')
            m = min(parse(Int, s), parse(Int, t))
            law[m] = get(law, m, big(0)) + parse(BigInt, c)
        end
        sum(values(law)) == factorial(big(n)) || error("n=$n: total ≠ n!")
    else
        # mintail guarda a contagem ACUMULADA #{M ≤ m}; converte para #{M = m}
        prev = big(0)
        for l in eachline(joinpath(OUT, "mintail_n$n.tsv"))
            m, c = split(l, '\t'); c = parse(BigInt, c)
            law[parse(Int, m)] = c - prev; prev = c
        end
    end
    law
end

"(s*, nível exato) ou nothing se nenhuma região atinge α."
function crit(law, n, α::Rational)
    N = factorial(big(n)); acc = big(0); best = nothing
    for m in sort!(collect(keys(law)))
        acc += law[m]
        acc // N ≤ α || break
        best = (m, acc // N)
    end
    # a cauda em mintail tem de ir além de s*, senão s* pode estar errado
    best !== nothing && best[1] == maximum(keys(law)) && error("n=$n: cauda curta demais")
    best
end

trunc4(x::Rational) = "0." * lpad(string(div(10^4 * numerator(x), denominator(x))), 4, '0')  # x < 1
# ξ* = 1 − 3s*/(n²−1) truncado PARA BAIXO: o valor impresso nunca passa do limiar exato, então
# "ξ_obs ≥ ξ* impresso" nunca deixa de rejeitar em M = s*.
xistar(s, n) = trunc4((n^2 - 1 - 3s) // (n^2 - 1))
cells(c, n) = c === nothing ? ["--", "--", "--"] : [string(c[1]), xistar(c[1], n), trunc4(c[2])]

αs = (1 // 10, 1 // 20, 1 // 100, 1 // 1000)
rows = Dict(n => [cells(crit(minlaw(n), n, α), n) for α in αs] for n in 4:19)

# Tabela 1: α = 0.05 e 0.01, n = 5..19
open(joinpath(@__DIR__, "tab_crit_rows.tex"), "w") do io
    println(io, "% Gerado por make_tab_crit.jl a partir de out/. Não edite à mão.")
    for n in 5:19
        println(io, join([string(n); rows[n][2]; rows[n][3]], " & "), "\\\\")
    end
end

# Apêndice: regrava as linhas de dados de tab_crit_full.tex (cabeçalho e legenda ficam) e
# relata cada célula que mudou.
full = joinpath(@__DIR__, "tab_crit_full.tex")
changed = 0
lines = map(eachline(full)) do l
    m = match(r"^(\d+) & (.*)\\\\$", l); m === nothing && return l
    n = parse(Int, m[1]); got = strip.(split(m[2], "&")); want = reduce(vcat, rows[n])
    for (k, (g, w)) in enumerate(zip(got, want))
        g == w || (println("apêndice n=$n coluna $(k+1): $g → $w"); global changed += 1)
    end
    join([string(n); want], " & ") * "\\\\"
end
write(full, join(lines, "\n") * "\n")
println("tab_crit_rows.tex e tab_crit_full.tex gravados; células alteradas no apêndice: $changed")

# ---------- Tabela 2: tamanho efetivo dos testes aproximados (n = 10..19, α = 5% e 1%) ----------
# Colunas de approx_size.tsv: n, alpha, exact, assintótica, assintótica+cc, Zhang, Zhang+cc.
# Os valores já são probabilidades exatas (floats de phase4.jl); o exato é recalculado aqui e
# conferido. Negrito: tamanho > α, decidido pelo valor antes de truncar.
size = Dict{Tuple{Int,Float64},Vector{Float64}}()
for (i, l) in enumerate(eachline(joinpath(OUT, "approx_size.tsv")))
    i == 1 && continue
    f = split(l, '\t'); size[(parse(Int, f[1]), parse(Float64, f[2]))] = parse.(Float64, f[3:7])
end
tr4(x::Float64) = "." * lpad(string(floor(Int, x * 10^4 + 1e-9)), 4, '0')   # x < 1
cell(x, α) = x > α + 1e-12 ? "\\textbf{$(tr4(x))}" : tr4(x)
for n in 10:19, (k, α) in ((2, 0.05), (3, 0.01))
    c = crit(minlaw(n), n, Rational(α == 0.05 ? 1 // 20 : 1 // 100))
    abs(Float64(c[2]) - size[(n, α)][1]) < 1e-12 || error("approx_size.tsv: exato n=$n α=$α diverge")
end
open(joinpath(@__DIR__, "tab_size_rows.tex"), "w") do io
    println(io, "% Gerado por make_tab_crit.jl a partir de out/approx_size.tsv. Não edite à mão.")
    for n in 10:19
        a, b = size[(n, 0.05)], size[(n, 0.01)]
        cols = [tr4(a[1]); cell(a[2], .05); cell(a[4], .05); cell(a[5], .05);
                tr4(b[1]); cell(b[2], .01); cell(b[4], .01); cell(b[5], .01)]
        println(io, join([string(n); cols], " & "), "\\\\")
    end
end

# ---------- Faixas citadas no texto (conferência; percentuais truncados) ----------
pct(x, d) = string(floor(Int, x * 100 * 10^d + 1e-9) / 10^d)
rng(v, d) = "$(pct(minimum(v), d))–$(pct(maximum(v), d))%"
for α in (0.05, 0.01)
    ns = 10:19
    println("α=$α, 10≤n≤19: assintótico ", rng([size[(n, α)][2] for n in ns], α == 0.01 ? 2 : 1),
            "; exato ", rng([size[(n, α)][1] for n in ns], 1))
end
for α in (0.10, 0.05, 0.01)   # só os cenários em que Zhang excede α, n ≥ 5
    v = [size[(n, α)][4] for n in 5:19 if size[(n, α)][4] > α + 1e-12]
    println("Zhang α=$α, excedências com 5≤n≤19: ", rng(v, 1), " (", rng(v, 3), ")")
end
println("assintótico α=0.05, 4≤n≤9: máximo ", pct(maximum(size[(n, 0.05)][2] for n in 4:9), 1), "%")
exc = [(n, α) for n in 4:19, α in (0.10, 0.05, 0.01) if size[(n, α)][4] > α + 1e-12]
println("Zhang excede o nível em $(length(exc)) cenários (4≤n≤19, α∈{.10,.05,.01})")
excc = [(n, α) for n in 4:19, α in (0.10, 0.05, 0.01) if size[(n, α)][5] > α + 1e-12]
println("Zhang+cc excede em: ", excc, " tamanho(s): ", [tr4(size[k][5]) for k in excc])
println("n=4 Zhang α=0.05: ", tr4(size[(4, 0.05)][4]))
println("tab_size_rows.tex gravado")
