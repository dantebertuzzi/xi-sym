# Fase 2, versão "pull": mesma DP de corner_dp.jl com camadas compactas.
#
# Camada v = subconjuntos A ⊂ {0..n−1} com |A| = v, indexados pelo posto colex de A.
# Só guardamos A canônico (A ≤ rev(A)); o espelho se obtém refletindo p ↦ n−1−p.
# Para cada A2 da camada v+1, puxamos de todo A = A2 \ {q} (q = nova última coluna).
# Cada A2 é independente ⇒ paralelo por blocos de postos.

include(joinpath(@__DIR__, "corner_dp.jl"))   # bnd, lbB, lbS, unilateral (testes)
using Base.Threads

const BINOM = [binomial(i, j) for i in 0:32, j in 0:32]
@inline C(i, j) = (j < 0 || j > i) ? 0 : @inbounds BINOM[i+1, j+1]

"Posto colex de A (0-based)."
@inline function rank(A::UInt32)
    r = 0; j = 0
    while A != 0
        b = trailing_zeros(A)
        j += 1
        r += C(b, j)
        A &= A - one(A)
    end
    r
end

"Subconjunto de tamanho v com posto colex r."
function unrank(r::Int, v::Int, n::Int)
    A = UInt32(0)
    for j in v:-1:1
        b = j - 1
        while C(b + 1, j) <= r
            b += 1
        end
        r -= C(b, j)
        A |= UInt32(1) << b
    end
    A
end

@inline function rev(A::UInt32, n)
    bitreverse(A) >> (32 - n)
end

# Entrada compacta: p (5 bits) | a (11 bits) | b (11 bits)
@inline pk(p, a, b) = UInt32(p) | (UInt32(a) << 5) | (UInt32(b) << 16)
@inline upk(x::UInt32) = (Int(x & 0x1f), Int((x >> 5) & 0x7ff), Int(x >> 16))

struct Layer{V}
    v::Int
    canon::Dict{Int,Int}        # posto de A canônico → índice local
    off::Vector{Int}            # entradas do índice local i: off[i]+1 : off[i+1]
    key::Vector{UInt32}
    cnt::Vector{V}
end

"Entradas de A (canônico ou não), refletindo p se preciso. Devolve (faixa, reflete?)."
@inline function lookup(L::Layer, A::UInt32, n)
    Ar = rev(A, n)
    flip = Ar < A
    Ac = flip ? Ar : A
    i = get(L.canon, rank(Ac), 0)
    i == 0 && return (1:0, flip)
    (L.off[i]+1:L.off[i+1], flip)
end

function corner_pull(::Type{V}, n::Int, s::Int, t::Int; track_a::Bool = true) where {V}
    @assert 2 <= n <= 25 && s < 2048 && t < 2048
    bufs = [(zeros(Int, n), zeros(Int, n)) for _ in 1:nthreads()]
    # camada 1
    canon = Dict{Int,Int}(); off = [0]; key = UInt32[]; cnt = V[]
    for q in 0:n-1
        A = UInt32(1) << q
        A <= rev(A, n) || continue
        a = track_a ? bnd(A, n) : 0
        bg, bw = bufs[1]
        (a + (track_a ? lbS(A, n, bg, bw) : 0) <= s && lbB(A, q, n) <= t) || continue
        canon[rank(A)] = length(off)
        push!(key, pk(q, a, 0)); push!(cnt, one(V)); push!(off, length(key))
    end
    L = Layer{V}(1, canon, off, key, cnt)

    for v in 1:n-1
        v2 = v + 1
        addS = v2 <= n - 1
        N2 = C(n, v2)
        nch = 4 * nthreads()
        chunks = [((c - 1) * N2 ÷ nch):(c * N2 ÷ nch - 1) for c in 1:nch]
        res = Vector{Any}(undef, nch)
        @threads :dynamic for c in 1:nch
            bg, bw = zeros(Int, n), zeros(Int, n)
            stride_a = s + 1; stride_q = (s + 1) * (t + 1)
            acc = zeros(V, n * stride_q)          # índice (q, a2, b2)
            touched = Int[]
            lr = Int[]; lo = Int[0]; lk = UInt32[]; lc = V[]
            for r2 in chunks[c]
                A2 = unrank(r2, v2, n)
                A2 <= rev(A2, n) || continue
                badd = (track_a && addS) ? bnd(A2, n) : 0
                lbs = (track_a && addS) ? lbS(A2, n, bg, bw) : 0
                rest = A2
                while rest != 0
                    q = trailing_zeros(rest); rest &= rest - one(rest)
                    lbq = lbB(A2, q, n)
                    A = A2 & ~(UInt32(1) << q)
                    rg, flip = lookup(L, A, n)
                    @inbounds for e in rg
                        p, a, b = upk(L.key[e])
                        flip && (p = n - 1 - p)
                        b2 = b + abs(q - p)
                        b2 + lbq > t && continue
                        a2 = a + badd
                        a2 + lbs > s && continue
                        idx = q * stride_q + b2 * stride_a + a2 + 1
                        iszero(acc[idx]) && push!(touched, idx)
                        acc[idx] += L.cnt[e]
                    end
                end
                isempty(touched) && continue
                for idx in touched
                    x = idx - 1
                    q = x ÷ stride_q; x -= q * stride_q
                    b2 = x ÷ stride_a; a2 = x - b2 * stride_a
                    push!(lk, pk(q, a2, b2)); push!(lc, acc[idx])
                    acc[idx] = zero(V)
                end
                empty!(touched)
                push!(lr, r2); push!(lo, length(lk))
            end
            res[c] = (lr, lo, lk, lc)
        end
        canon = Dict{Int,Int}(); off = [0]; key = UInt32[]; cnt = V[]
        for c in 1:nch
            lr, lo, lk, lc = res[c]
            base = length(key)
            append!(key, lk); append!(cnt, lc)
            for (i, r2) in enumerate(lr)
                canon[r2] = length(off)
                push!(off, base + lo[i+1])
            end
            res[c] = nothing
        end
        L = Layer{V}(v2, canon, off, key, cnt)
    end
    M = zeros(Int128, s + 1, t + 1)
    rg, _ = lookup(L, UInt32((UInt64(1) << n) - 1), n)
    for e in rg
        _, a, b = upk(L.key[e])
        M[a+1, b+1] += L.cnt[e]
    end
    M
end

corner_pull(n::Int, s::Int, t::Int; kw...) =
    n <= 20 ? corner_pull(Int64, n, s, t; kw...) : corner_pull(Int128, n, s, t; kw...)

"Lei unilateral truncada em b ≤ t: f[b+1] = #{π : S(π) = b}, b = 0..t (usa a DP pull com s = ∞)."
function unilateral_trunc(n::Int, t::Int)
    M = corner_pull(n, 0, t; track_a = false)
    vec(M[1, :])
end
