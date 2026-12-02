using XiSym, Test, Random

# força bruta independente: S e S⁻¹ diretamente das permutações
function brute_pvalue(n, m)
    perms = Vector{Vector{Int}}()
    function rec(p, rest)
        isempty(rest) && (push!(perms, copy(p)); return)
        for (i, v) in enumerate(rest)
            push!(p, v); rec(p, deleteat!(copy(rest), i)); pop!(p)
        end
    end
    rec(Int[], collect(1:n))
    S(p) = sum(abs(p[i+1] - p[i]) for i in 1:n-1)
    count(p -> min(S(p), S(invperm(p))) <= m, perms) // length(perms)
end

@testset "XiSym" begin
    @testset "p-valor exato = força bruta (n ≤ 8)" begin
        for n in 3:8, m in n-1:div(n^2, 2)
            @test XiSym.pvalue_M_exact(n, m) == brute_pvalue(n, m)
        end
    end

    @testset "estatística" begin
        x = [1.0, 2.0, 3.0, 4.0, 5.0]
        r = xisym(x, x .^ 2)                 # monótona: S = n − 1
        @test r.S == 4 && r.Sinv == 4 && r.M == 4
        @test r.xi_sym ≈ 1 - 3 * 4 / 24
        @test_throws ArgumentError xisym([1, 1, 2], [1, 2, 3])
        # invariância a transformações monótonas
        rng = MersenneTwister(1)
        a = randn(rng, 12); b = randn(rng, 12)
        @test xisym(a, b).M == xisym(exp.(a), 3 .* b .+ 1).M
        # simetria: trocar x e y troca as direções
        @test xisym(a, b).xi_xy ≈ xisym(b, a).xi_yx
    end

    @testset "métodos" begin
        @test pvalue_M(10, 21).method == :exact
        @test pvalue_M(40, 300).method == :approx
        p = xisym_pvalue(collect(1.0:15.0), collect(1.0:15.0))
        @test p.method == :exact && p.pvalue == 2 / factorial(15)
    end

    @testset "aproximação próxima do exato na cauda (n = 14..15)" begin
        for n in 14:15, m in n-1:div(n^2, 2)
            pe = XiSym.pvalue_M_exact(n, m)
            pe === nothing && continue
            Float64(pe) > 0.10 && break
            @test abs(XiSym.pvalue_approx(n, m) - Float64(pe)) < 0.003
        end
    end

    @testset "valores críticos" begin
        cv = critical_value(14, 0.05)
        @test cv.s == 45 && cv.level ≤ 0.05
        @test XiSym.pvalue_M_exact(14, cv.s + 1) > 0.05
    end
end
