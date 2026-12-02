# Figura 1 do paper: tamanho real a 5% e 1% e erro máximo na cauda, contra n.
# Uso: julia paper/make_figures.jl   (lê out/approx_size.tsv e out/approx_error.md)
using CairoMakie

const OUT = joinpath(@__DIR__, "..", "out")

# --- dados
rows = [split(l, '\t') for l in readlines(joinpath(OUT, "approx_size.tsv"))[2:end]]
size_at(α) = begin
    r = [x for x in rows if parse(Float64, x[2]) == α && parse(Int, x[1]) >= 6]
    n = [parse(Int, x[1]) for x in r]
    col(j) = [parse(Float64, x[j]) for x in r]
    (; n, exact = col(3), asym = col(4), zhang = col(6), zcc = col(7))
end
err = begin
    L = [l for l in readlines(joinpath(OUT, "approx_error.md")) if occursin(r"^\| \d", l)]
    v = [strip.(split(strip(l, '|'), '|')) for l in L]
    v = [x for x in v if parse(Int, x[1]) >= 6]
    (; n = [parse(Int, x[1]) for x in v], asym = [parse(Float64, x[2]) for x in v],
       zhang = [parse(Float64, x[4]) for x in v], zcc = [parse(Float64, x[5]) for x in v])
end

# --- estilo (paleta validada: azul, laranja, aqua; referência exata em tinta de texto)
const INK = colorant"#1f1f1f"; const GRID = colorant"#e6e6e6"; const MUTED = colorant"#6b6b6b"
const C_ASYM = colorant"#257de0"; const C_Z = colorant"#f47230"; const C_ZCC = colorant"#00b894"
series = [
    (:exact, "exact (max. attainable)", INK,    :circle,   :solid),
    (:asym,  "asymptotic",              C_ASYM, :rect,     :solid),
    (:zhang, "Zhang",                   C_Z,    :utriangle, :solid),
    (:zcc,   "Zhang + cc",              C_ZCC,  :diamond,  :dash),
]

set_theme!(Theme(fontsize = 9, font = "TeX Gyre Heros",
    Axis = (xgridcolor = GRID, ygridcolor = GRID, xgridwidth = 0.6, ygridwidth = 0.6,
            leftspinecolor = MUTED, bottomspinecolor = MUTED, topspinevisible = false,
            rightspinevisible = false, xtickcolor = MUTED, ytickcolor = MUTED,
            xticklabelcolor = INK, yticklabelcolor = INK, titlesize = 9, titlefont = :regular)))

fig = Figure(size = (7.0 * 72, 2.55 * 72), figure_padding = (4, 8, 4, 4))

function panel!(pos, d, α, title)
    ax = Axis(fig[1, pos]; title, xlabel = "n", ylabel = pos == 1 ? "actual size" : "",
              xticks = 6:2:19)
    hlines!(ax, [α]; color = MUTED, linewidth = 1, linestyle = :dot)
    text!(ax, 6.2, α; text = "nominal", color = MUTED, fontsize = 7.5, align = (:left, :bottom))
    for (k, lab, c, m, ls) in series
        y = getproperty(d, k)
        lines!(ax, d.n, y; color = c, linewidth = 1.5, linestyle = ls)
        scatter!(ax, d.n, y; color = c, marker = m, markersize = 6,
                 strokecolor = :white, strokewidth = 0.8, label = lab)
    end
    ax
end
a1 = panel!(1, size_at(0.05), 0.05, "(a) nominal α = 0.05")
a2 = panel!(2, size_at(0.01), 0.01, "(b) nominal α = 0.01")

ax3 = Axis(fig[1, 3]; title = "(c) max. tail error |p̂ − p|", xlabel = "n",
           yscale = log10, xticks = 6:2:19,
           yticks = ([0.001, 0.003, 0.01, 0.03, 0.1], ["0.001", "0.003", "0.01", "0.03", "0.1"]))
for (k, lab, c, m, ls) in series[2:end]
    y = getproperty(err, k)
    lines!(ax3, err.n, y; color = c, linewidth = 1.5, linestyle = ls)
    scatter!(ax3, err.n, y; color = c, marker = m, markersize = 6, strokecolor = :white, strokewidth = 0.8)
end
hlines!(ax3, [0.0031]; color = MUTED, linewidth = 1, linestyle = :dot)
text!(ax3, 19, 0.0031; text = "MC s.e., B = 5000", color = MUTED, fontsize = 7.5, align = (:right, :bottom))

Legend(fig[2, 1:3], a1; orientation = :horizontal, framevisible = false, labelsize = 8.5,
       patchsize = (18, 8), padding = (0, 0, 0, 0))
rowgap!(fig.layout, 2)

save(joinpath(@__DIR__, "fig_size.pdf"), fig)
save(joinpath(@__DIR__, "fig_size.png"), fig; px_per_unit = 3)
println("ok: paper/fig_size.pdf")
