include(joinpath(@__DIR__, "corner_pull.jl"))
include(joinpath(@__DIR__, "test_corner.jl"))   # carrega load_joint e roda os testes antigos
for n in 2:12
    smax = div(n^2, 2)
    @assert corner_pull(n, smax, smax) == load_joint(n) "pull: lei conjunta difere em n=$n"
    @assert unilateral_trunc(n, smax) == unilateral(n) "pull: unilateral difere em n=$n"
end
println("ok: corner_pull = força bruta (lei conjunta inteira) para n = 2..12")
for n in 13:14
    J = load_joint(n); s = 3n
    @assert corner_pull(n, s, s + 5) == J[1:s+1, 1:s+6] "pull: canto difere em n=$n"
end
println("ok: canto truncado bate para n = 13, 14")
