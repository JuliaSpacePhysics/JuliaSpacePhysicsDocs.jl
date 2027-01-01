using Test
using JuliaSpacePhysicsDocs

module DummyPkg end

@testset "prepare_readme_index" begin
    mktempdir() do dir
        mkpath(joinpath(dir, "docs", "src"))
        write(joinpath(dir, "docs", "src", "method.md"), "# Method\n\n## Quality Criterion (`issuccess`)\n")
        write(
            joinpath(dir, "README.md"),
            """
            # DummyPkg

            See [Method](docs/src/method.md), [Quality](docs/src/method.md#quality-criterion-issuccess), and [test](test/runtests.jl).

            ## Quickstart

            ```julia
            using Pkg; Pkg.add("DummyPkg")
            using DummyPkg
            ```
            """,
        )

        out = prepare_readme_index(DummyPkg; root = dir, quickstart = :example)
        text = read(out, String)
        @test occursin("EditURL = \"../../README.md\"", text)
        @test occursin("```@example quickstart\nusing DummyPkg", text)
        @test !occursin("Pkg.add", text)
        @test occursin("[Method](method.md)", text)
        @test occursin("[Quality](@ref \"Quality Criterion (`issuccess`)\")", text)
        @test occursin("https://github.com/JuliaSpacePhysics/DummyPkg.jl/blob/main/test/runtests.jl", text)

        out_repl = prepare_readme_index(DummyPkg; root = dir, quickstart = :repl)
        @test occursin("```@repl quickstart\n", read(out_repl, String))

        out_static = prepare_readme_index(DummyPkg; root = dir, quickstart = nothing)
        @test occursin("```julia\nusing Pkg;", read(out_static, String))
    end
end
