# Fase 2: DP subfatorial para o "canto" G(s,t) = #{π : S(π) ≤ s, S(π⁻¹) ≤ t}.
#
# Percorre os valores v = 1..n, escolhendo a coluna (posição) pos(v).
# Estado após v passos: A = conjunto de colunas usadas (bitmask), p = pos(v),
#   a = Σ_{c=1}^{v} bnd(A_c)   (identidade de cortes: S(π) = Σ_{c=1}^{n-1} bnd(A_c),
#                               bnd(A) = #{i : exatamente um de i, i+1 em A}),
#   b = Σ_{u<v} |pos(u+1) − pos(u)| = parcial de S(π⁻¹).
# Poda: a + (n−1−v) > s  ou  b + (n−v) > t  ⇒ descarta (cada passo restante soma ≥ 1).
#
# Complexidade: O(2ⁿ · n² · #(a,b) vivos), contra n! da força bruta.

const T = Int128

@inline bnd(A::UInt32, n) = count_ones((A ⊻ (A >> 1)) & ((UInt32(1) << (n - 1)) - one(UInt32)))

@inline key(A, p, a, b) = UInt64(A) | (UInt64(p) << 26) | (UInt64(a) << 31) | (UInt64(b) << 46)
@inline unkey(k) = (UInt32(k & 0x3ffffff), Int((k >> 26) & 0x1f), Int((k >> 31) & 0x7fff), Int(k >> 46))

"""
Cota inferior do que S(π⁻¹) ainda vai somar: a partir da coluna p, visitar todas as colunas livres
de uma reta custa pelo menos (R − L) + min(|p − L|, |p − R|).
"""
@inline function lbB(A::UInt32, p, n)
    free = ~A & ((UInt32(1) << n) - one(UInt32))
    free == 0 && return 0
    L = trailing_zeros(free); R = 31 - leading_zeros(free)
    (R - L) + min(abs(p - L), abs(p - R))
end

"""
Cota inferior do que S(π) ainda vai somar (termos bnd(A_c), c = v+1..n−1).
Cada lacuna i de colunas livres (tamanho gᵢ, peso wᵢ = 2 se interna, 1 se toca a borda) contribui
≥ wᵢ em cada passo em que ainda existe (restos de lacunas nunca têm peso menor). Com uma coluna por
passo, o mínimo de Σ wᵢ (Cᵢ − 1) é dado pela regra de Smith (ordenar por gᵢ/wᵢ).
"""
function lbS(A::UInt32, n, buf_g::Vector{Int}, buf_w::Vector{Int})
    free = ~A & ((UInt32(1) << n) - one(UInt32))
    k = 0
    while free != 0
        lo = trailing_zeros(free)
        run = trailing_ones(free >> lo)
        hi = lo + run - 1
        k += 1
        buf_g[k] = run
        buf_w[k] = (lo == 0 || hi == n - 1) ? 1 : 2
        free &= ~(((UInt32(1) << run) - one(UInt32)) << lo)
    end
    k == 0 && return 0
    # Smith: interna (w=2) de tamanho g equivale a razão g/2; borda (w=1) razão g.
    # Ordenação por inserção (k ≤ ~n/2).
    @inbounds for i in 2:k
        g, w = buf_g[i], buf_w[i]
        j = i - 1
        while j >= 1 && buf_g[j] * w > g * buf_w[j]
            buf_g[j+1] = buf_g[j]; buf_w[j+1] = buf_w[j]; j -= 1
        end
        buf_g[j+1] = g; buf_w[j+1] = w
    end
    C = 0; lb = 0
    @inbounds for i in 1:k
        C += buf_g[i]
        lb += buf_w[i] * (C - 1)
    end
    lb
end

"""
    corner(n, s, t) -> Matrix{Int128}

C[a+1, b+1] = #{π : S(π)=a, S(π⁻¹)=b} para a ≤ s, b ≤ t (canto inferior da lei conjunta).
Com s = t = ⌊n²/2⌋ devolve a lei conjunta inteira.
"""
corner(n::Int, s::Int, t::Int) = n <= 20 ? corner(Int64, n, s, t) : corner(Int128, n, s, t)

function corner(::Type{V}, n::Int, s::Int, t::Int) where {V}
    @assert 2 <= n <= 25
    bg = zeros(Int, n); bw = zeros(Int, n)
    cur = Dict{UInt64,V}()
    # Simetria de reflexão q ↦ n−1−q preserva S(π) e S(π⁻¹): basta começar na metade esquerda.
    for q in 0:(n-1)÷2                   # v = 1
        A = UInt32(1) << q
        a = n - 1 >= 1 ? bnd(A, n) : 0
        mult = (2q == n - 1) ? 1 : 2
        (a + lbS(A, n, bg, bw) <= s && lbB(A, q, n) <= t) && (cur[key(A, q, a, 0)] = mult)
    end
    for v in 1:n-1                       # vai de v para v+1 valores colocados
        nxt = Dict{UInt64,V}()
        sizehint!(nxt, length(cur))
        addS = v + 1 <= n - 1            # bnd(A_{v+1}) só entra para c ≤ n−1
        for (k, cnt) in cur
            A, p, a, b = unkey(k)
            free = ~A & ((UInt32(1) << n) - one(UInt32))
            while free != 0
                q = trailing_zeros(free)
                free &= free - one(free)
                A2 = A | (UInt32(1) << q)
                b2 = b + abs(q - p)
                b2 + lbB(A2, q, n) > t && continue
                a2 = addS ? a + bnd(A2, n) : a
                a2 + (addS ? lbS(A2, n, bg, bw) : 0) > s && continue
                k2 = key(A2, q, a2, b2)
                nxt[k2] = get(nxt, k2, zero(V)) + cnt
            end
        end
        cur = nxt
    end
    C = zeros(T, s + 1, t + 1)
    for (k, cnt) in cur
        _, _, a, b = unkey(k)
        C[a+1, b+1] += cnt
    end
    C
end

"Lei unilateral de S: f[s+1] = #{π : S(π)=s}, pela mesma DP só com o eixo de S(π⁻¹)."
function unilateral(n::Int)
    smax = div(n^2, 2)
    cur = Dict{Tuple{UInt32,Int,Int},T}()
    for q in 0:n-1
        cur[(UInt32(1) << q, q, 0)] = 1
    end
    for v in 1:n-1
        nxt = Dict{Tuple{UInt32,Int,Int},T}()
        for ((A, p, b), cnt) in cur
            free = ~A & ((UInt32(1) << n) - one(UInt32))
            while free != 0
                q = trailing_zeros(free)
                free &= free - one(free)
                k2 = (A | (UInt32(1) << q), q, b + abs(q - p))
                nxt[k2] = get(nxt, k2, zero(T)) + cnt
            end
        end
        cur = nxt
    end
    f = zeros(T, smax + 1)
    for ((_, _, b), cnt) in cur
        f[b+1] += cnt
    end
    f            # lei de S(π⁻¹) = lei de S(π)
end

"#{π : M(π) ≤ s} = 2·F_S(s) − G(s,s)."
function min_cdf(n::Int, s::Int, f = unilateral(n))
    F = sum(f[1:min(s + 1, end)])
    G = sum(corner(n, s, s))
    2F - G
end
