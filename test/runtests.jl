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
