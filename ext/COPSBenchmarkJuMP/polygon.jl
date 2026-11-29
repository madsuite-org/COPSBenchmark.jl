# Find the polygon of maximal area, among polygons with nv sides and
#   diameter d <= 1

#   This is problem 1 in the COPS (Version 3) collection of
#   E. Dolan and J. More'
#   see "Benchmarking Optimization Software with COPS 3.0"
#   Argonne National Labs Technical Report ANL/MCS-TM-273 (2004)

# This file has been adapted from https://github.com/JuliaSmoothOptimizers/OptimizationProblems.jl

function COPSBenchmark.polygon_model(::JuMPBackend, n::Int)
    nlp = Model()
    N = div(n, 2)
    # AMPL start: r[i] = 4i(nv+1-i)/(nv+1)^2 and theta[i] = pi*i/nv for i < nv;
    # r[nv] and theta[nv] keep the default start 0.
    @variable(nlp, 0 <= r[i = 1:N] <= 1, start = i < N ? 4 * i * (N + 1 - i) / (N + 1)^2 : 0.0)
    @variable(nlp, 0 <= θ[i = 1:N] <= π, start = i < N ? π * i / N : 0.0)

    # impose an order to the angles
    @constraint(nlp, θ[N] == π)
    @constraint(nlp, r[N] == 0)
    for i = 1:(N - 1)
        @constraint(nlp, θ[i + 1] - θ[i] >= 0.0)
    end
    for i = 1:(N - 1)
        for j = (i + 1):N
            @constraint(nlp, r[i]^2 + r[j]^2 - 2 * r[i] * r[j] * cos(θ[i] - θ[j]) - 1 <= 0)
        end
    end

    @objective(nlp, Min, -0.5 * sum(r[i] * r[i + 1] * sin(θ[i + 1] - θ[i]) for i = 1:(N - 1)))
    return nlp
end
