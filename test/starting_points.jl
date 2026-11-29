# Starting points against the `let` statements of the COPS 3.0 AMPL models
# (https://www.mcs.anl.gov/~more/cops/cops-3.0.zip).  The expected values are
# written out from the AMPL data files and do not call the package.

using Test
using JuMP
using ExaModels
using COPSBenchmark

# AMPL grids k in 0..nh, stored 1-based.
const _NH = 10
const _K = 0:_NH

# Collocation start shared by gasoil and methanol:
#   v[i,s] := bc[s] for i <= itau[1], then z[j,s] on itau[j-1]+1..itau[j],
#   then z[nm,s] after itau[nm]; itau[i] := min(nh, floor(tau[i]/h)+1).
function _ampl_collocation_v(nh, tau, z, bc)
    nm, ne = size(z)
    h = tau[nm] / nh
    itau = [min(nh, floor(Int, tau[i] / h) + 1) for i in 1:nm]
    v = zeros(nh, ne)
    for i in 1:itau[1], s in 1:ne
        v[i, s] = bc[s]
    end
    for j in 2:nm, i in itau[j-1]+1:itau[j], s in 1:ne
        v[i, s] = z[j, s]
    end
    for i in itau[nm]+1:nh, s in 1:ne
        v[i, s] = z[nm, s]
    end
    return v
end

const _GASOIL_TAU = [0, 0.025, 0.05, 0.075, 0.10, 0.125, 0.150, 0.175, 0.20, 0.225, 0.250,
                     0.30, 0.35, 0.40, 0.45, 0.50, 0.55, 0.65, 0.75, 0.85, 0.95]
const _GASOIL_Z = [
    1.0000 0; 0.8105 0.2000; 0.6208 0.2886; 0.5258 0.3010; 0.4345 0.3215; 0.3903 0.3123;
    0.3342 0.2716; 0.3034 0.2551; 0.2735 0.2258; 0.2405 0.1959; 0.2283 0.1789; 0.2071 0.1457;
    0.1669 0.1198; 0.1530 0.0909; 0.1339 0.0719; 0.1265 0.0561; 0.1200 0.0460; 0.0990 0.0280;
    0.0870 0.0190; 0.0770 0.0140; 0.0690 0.0100]
const _METHANOL_TAU = [0, 0.050, 0.065, 0.080, 0.123, 0.233, 0.273, 0.354, 0.397, 0.418,
                       0.502, 0.553, 0.681, 0.750, 0.916, 0.937, 1.122]
const _METHANOL_Z = [
    1.0000 0 0; 0.7085 0.1621 0.0811; 0.5971 0.1855 0.0965; 0.5537 0.1989 0.1198;
    0.3684 0.2845 0.1535; 0.1712 0.3491 0.2097; 0.1198 0.3098 0.2628; 0.0747 0.3576 0.2467;
    0.0529 0.3347 0.2884; 0.0415 0.3388 0.2757; 0.0261 0.3557 0.3167; 0.0208 0.3483 0.2954;
    0.0085 0.3836 0.2950; 0.0053 0.3611 0.2937; 0.0019 0.3609 0.2831; 0.0018 0.3485 0.2846;
    0.0006 0.3698 0.2899]

# Expected starts as (variable name => values), in the order the variables are
# declared; the ExaModels x0 is their concatenation in column-major order.
function _ampl_starts(name)
    nh = _NH; k = _K
    if name == :chain
        # chain.dat: a = 1, b = 3, tmin = 0.25
        u  = 4 * 2 .* (k ./ nh .- 0.25)
        x1 = 4 * 2 .* (k ./ nh) .* (0.5 .* k ./ nh .- 0.25) .+ 1
        return (4nh + 4,), [:u => u, :x1 => x1, :x2 => x1 .* u, :x3 => u]
    elseif name == :robot
        z = zeros(nh + 1)
        return (nh,), [:rho => fill(4.5, nh + 1), :the => (2pi / 3) .* (k ./ nh) .^ 2,
            :phi => fill(pi / 4, nh + 1), :rho_dot => z, :the_dot => (4pi / 3) .* (k ./ nh),
            :phi_dot => z, :u_rho => z, :u_the => z, :u_phi => z, :tf => [1.0]]
    elseif name == :steering
        x = hcat(zeros(nh + 1), 5 .* k ./ nh, 45 .* k ./ nh, zeros(nh + 1))
        return (nh,), [:u => zeros(nh + 1), :x => x, :tf => [1.0]]
    elseif name == :polygon
        nv = 10
        i = 1:nv-1
        r = vcat(4 .* i .* (nv + 1 .- i) ./ (nv + 1)^2, 0.0)
        θ = vcat(pi .* i ./ nv, 0.0)
        return (2nv,), [:r => r, :θ => θ]
    elseif name == :gasoil
        # gasoil.dat: param bc := 1 1 2 0;  theta := 0, w := 0
        v = _ampl_collocation_v(nh, _GASOIL_TAU, _GASOIL_Z, [1.0, 0.0])
        nc, ne = 4, 2
        uc = [v[i, s] for i in 1:nh, j in 1:nc, s in 1:ne]
        return (nh,), [:theta => zeros(3), :v => v, :w => zeros(nh, nc, ne), :uc => uc,
            :Duc => zeros(nh, nc, ne)]
    elseif name == :methanol
        # methanol.dat: param bc := 1 1 2 0 3 0;  theta := 1, w := 0
        v = _ampl_collocation_v(nh, _METHANOL_TAU, _METHANOL_Z, [1.0, 0.0, 0.0])
        nc, ne = 3, 3
        uc = [v[i, s] for i in 1:nh, j in 1:nc, s in 1:ne]
        return (nh,), [:theta => ones(5), :v => v, :w => zeros(nh, nc, ne), :uc => uc,
            :Duc => zeros(nh, nc, ne)]
    end
end

_start(x::AbstractArray) = collect(start_value.(x))
_start(x) = [start_value(x)]

@testset "AMPL starting point: $name" for name in (:chain, :robot, :steering, :polygon, :gasoil, :methanol)
    args, expected = _ampl_starts(name)
    f = getfield(COPSBenchmark, Symbol(name, :_model))

    jm = f(COPSBenchmark.JuMPBackend(), args...)
    for (var, val) in expected
        @test _start(jm[var]) ≈ val atol = 1e-12
    end

    em = f(COPSBenchmark.ExaModelsBackend(), args...)
    @test em.meta.x0 ≈ reduce(vcat, vec.(last.(expected))) atol = 1e-12
end
