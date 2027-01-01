using Test
using JuliaSpacePhysicsDocs

module DummyPkg end

const README = """
# DummyPkg

See [Method](docs/src/method.md), [Quality](docs/src/method.md#quality-criterion-issuccess), and [test](test/runtests.jl).

## Quickstart

```julia
using Pkg; Pkg.add("DummyPkg")

# not skipped for mentioning Pkg.add
x = [1, 2]  # αβ
sum(x)      # total
# a multi-line statement
map(x) do v
    2v
end
reverse(x);  # hidden
for v in x
    global last_v = v
end
struct Fig end
Base.show(io::IO, ::MIME"image/png", ::Fig) = print(io, "png")
Fig()
```

## More

```julia
last_v + 1
```

```julia
undefined_name
```
"""

const FIRST_BLOCK = """
```julia
using Pkg; Pkg.add("DummyPkg")

# not skipped for mentioning Pkg.add
x = [1, 2]  # αβ
sum(x)      # total
#> 3
# a multi-line statement
map(x) do v
    2v
end
#> 2-element Vector{Int64}:
#>  2
#>  4
reverse(x);  # hidden
for v in x
    global last_v = v
end
struct Fig end
Base.show(io::IO, ::MIME"image/png", ::Fig) = print(io, "png")
Fig()
#> (figure below)
```

![](index-1.png)
"""

@testset "prepare_readme_index" begin
    mktempdir() do dir
        src = mkpath(joinpath(dir, "docs", "src"))
        write(joinpath(src, "method.md"), "# Method\n\n## Quality Criterion (`issuccess`)\n")
        write(joinpath(dir, "README.md"), README)
        index(; kw...) = read(prepare_readme_index(DummyPkg; root = dir, kw...), String)

        text = index()
        @test occursin("EditURL = \"../../README.md\"", text)
        @test occursin("[Method](method.md)", text)
        @test occursin("[Quality](@ref \"Quality Criterion (`issuccess`)\")", text)
        @test occursin("https://github.com/JuliaSpacePhysics/DummyPkg.jl/blob/main/test/runtests.jl", text)
        @test occursin(FIRST_BLOCK, text)
        @test read(joinpath(src, "index-1.png"), String) == "png"
        @test occursin("```julia\nlast_v + 1\n```", text)

        @test !occursin("#>", index(; evaluate = 0))
        @test occursin("last_v + 1\n#> 3\n", index(; evaluate = 2))  # blocks share one module
        @test_logs (:error, r"undefined_name") @test_throws UndefVarError index(; evaluate = typemax(Int))
    end
end

@testset "build_docs" begin
    mktempdir() do dir
        # `make.jl` runs as in a package: loaded by name, in a git repository with a GitHub remote
        write(joinpath(mkpath(joinpath(dir, "src")), "TinyPkg.jl"), "module TinyPkg\n\"Answer\"\nf() = 42\nexport f\nend\n")
        write(joinpath(dir, "Project.toml"), "name = \"TinyPkg\"\nuuid = \"6e1dd9ec-92ed-4c8c-9d57-6ef3d3a2a7f1\"\nversion = \"0.1.0\"\n")
        write(joinpath(dir, "README.md"), "# TinyPkg\n\n[API](docs/src/api.md)\n\n```julia\nusing Pkg; Pkg.add(\"TinyPkg\")\nusing TinyPkg\nf()\n```\n")
        write(joinpath(mkpath(joinpath(dir, "docs", "src")), "api.md"), "# API\n\n```@autodocs\nModules = [TinyPkg]\n```\n")
        make = joinpath(dir, "docs", "make.jl")
        write(make, "using TinyPkg, JuliaSpacePhysicsDocs\nbuild_docs(TinyPkg; pages = [\"Home\" => \"index.md\", \"API\" => \"api.md\"])\n")
        run(`git -C $dir init -q -b main`)
        run(`git -C $dir remote add origin https://github.com/JuliaSpacePhysics/TinyPkg.jl.git`)
        run(`git -C $dir add .`)
        run(`git -C $dir -c user.name=test -c user.email=test@example.com commit -qm init`)

        push!(LOAD_PATH, dir, "@stdlib")
        try
            # Without the CI variables `deploydocs` finds nothing to deploy to
            withenv(() -> Base.include(Main, make), "CI" => nothing, "GITHUB_ACTIONS" => nothing, "GITHUB_REPOSITORY" => nothing)
        finally
            resize!(LOAD_PATH, length(LOAD_PATH) - 2)
        end
        html = read(joinpath(dir, "docs", "build", "index.html"), String)
        @test occursin("Pkg.add(&quot;TinyPkg&quot;)", html)
        @test occursin("#&gt; 42", html)
        @test occursin("https://JuliaSpacePhysics.github.io/TinyPkg.jl", html)
        @test isfile(joinpath(dir, "docs", "build", "api", "index.html"))
    end
end
