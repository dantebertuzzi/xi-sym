# Lei nula exata conjunta de (S(π), S(π⁻¹)) por força bruta paralela.
# S(π) = Σ_{i<n} |π(i+1) − π(i)|;  ξ_n(X,Y) = 1 − 3S(π)/(n² − 1).
# Sob H₀ (sem empates), π é uniforme em S_n; ξ_n(Y,X) usa π⁻¹.
# Uso: julia -t auto enumerate.jl NMIN NMAX

using Base.Threads

@inline function Ssum(p)
    s = 0
    @inbounds for i in 1:length(p)-1
        s += abs(p[i+1] - p[i])
    end
    s
end

@inline function invS!(inv, p)
    @inbounds for i in eachindex(p)
        inv[p[i]] = i
    end
    Ssum(inv)
end

# Algoritmo de Heap (iterativo) sobre p[2:n], com p[1] fixo.
function heap_rest!(J, p, inv)
    n = length(p)
    m = n - 1
    c = zeros(Int, m)
    @inbounds J[Ssum(p)+1, invS!(inv, p)+1] += 1
    i = 1
    @inbounds while i < m
        if c[i+1] < i
            if iseven(i)
                p[2], p[i+2] = p[i+2], p[2]
            else
                p[c[i+1]+2], p[i+2] = p[i+2], p[c[i+1]+2]
            end
            J[Ssum(p)+1, invS!(inv, p)+1] += 1
            c[i+1] += 1
            i = 1
        else
            c[i+1] = 0
            i += 1
        end
    end
    J
end

"Matriz J[s+1, t+1] = #{π ∈ S_n : S(π)=s, S(π⁻¹)=t}."
function joint(n)
    smax = div(n^2, 2)
    parts = [zeros(Int, smax + 1, smax + 1) for _ in 1:n]
    @threads for v in 1:n
        p = [v; setdiff(1:n, v)]
        heap_rest!(parts[v], p, zeros(Int, n))
    end
    reduce(+, parts)
end

"Lei de min(S, S⁻¹): vetor indexado por s = 0..smax."
function minlaw(J)
    k = size(J, 1)
    d = zeros(Int, k)
    for s in 1:k, t in 1:k
        d[min(s, t)] += J[s, t]
    end
    d
end

if abspath(PROGRAM_FILE) == @__FILE__
    nmin = parse(Int, get(ARGS, 1, "2"))
    nmax = parse(Int, get(ARGS, 2, "10"))
    mkpath(joinpath(@__DIR__, "out"))
    for n in nmin:nmax
        t = @elapsed J = joint(n)
        @assert sum(J) == factorial(n)
        @assert J == J'                     # simetria S ↔ S⁻¹
        d = minlaw(J)
        first_s = n - 1                     # S(π) ≥ n − 1
        last_s = findlast(!iszero, d) - 1
        println("n = $n  ($(round(t, digits=2)) s)  min(S,S⁻¹), s = $first_s..$last_s:")
        println("  ", join(d[first_s+1:last_s+1], ", "))
        open(joinpath(@__DIR__, "out", "joint_n$(n).tsv"), "w") do io
            for s in 0:size(J,1)-1, u in 0:size(J,1)-1
                J[s+1, u+1] > 0 && println(io, s, '\t', u, '\t', J[s+1, u+1])
            end
        end
    end
end
