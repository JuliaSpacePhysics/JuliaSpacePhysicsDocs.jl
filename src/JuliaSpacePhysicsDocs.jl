module JuliaSpacePhysicsDocs

using Documenter
using REPL

export prepare_readme_index, build_docs

function _github_slug(heading)
    s = lowercase(replace(strip(heading), r"[^A-Za-z0-9 \-]" => ""))
    return replace(s, r" +" => "-")
end

function _rewrite_readme_links(readme, src_dir, blob_base)
    readme = replace(readme, r"\]\(docs/src/([^)#]+\.md)#([^)]+)\)" => function (m)
        page, slug = match(r"\]\(docs/src/([^)#]+\.md)#([^)]+)\)", m).captures
        path = joinpath(src_dir, page)
        isfile(path) || error("README link target does not exist: docs/src/$page")
        for line in eachline(path)
            hm = match(r"^#+\s+(.+)$", line)
            if !isnothing(hm) && _github_slug(hm[1]) == slug
                return "](@ref \"$(strip(hm[1]))\")"
            end
        end
        error("README link fragment #$slug not found in docs/src/$page")
    end)
    return replace(
        readme,
        "](docs/src/" => "](",
        "](test/" => "]($blob_base/test/",
        "](src/" => "]($blob_base/src/",
    )
end

# Source of each top-level statement in `code` (with its leading and trailing comments) => its expression
function _statements(code)
    stmts = Pair{String, Any}[]
    i = 1
    while i <= ncodeunits(code)
        ex, next = Meta.parse(code, i)
        stop = something(findnext('\n', code, prevind(code, next)), lastindex(code))
        push!(stmts, code[i:stop] => ex)
        i = nextind(code, stop)
    end
    return stmts
end

# Replace `Pkg.add(...)` calls by `nothing`: running them would swap the checkout being documented
# for the registered release.
_skip_install(ex) = ex
function _skip_install(ex::Expr)
    Meta.isexpr(ex, :call) && ex.args[1] == :(Pkg.add) && return nothing
    return Expr(ex.head, map(_skip_install, ex.args)...)
end

# Evaluate `code` in `sandbox` and return it with each result as a `#> ` comment below its statement.
# Figures are passed to `savefig`. Assignments and statements ending in `;` show no result.
function _annotate(savefig, sandbox, code)
    io = IOBuffer()
    for (src, ex) in _statements(code)
        print(io, src)
        value = try
            Core.eval(sandbox, REPL.softscope(_skip_install(ex)))
        catch
            @error "README.md code failed:\n$src"
            rethrow()
        end
        if isnothing(value) || Meta.isexpr(ex, (:(=), :function)) || REPL.ends_with_semicolon(src)
            continue
        elseif Base.invokelatest(showable, "image/png", value)
            savefig(Base.invokelatest(repr, "image/png", value))
            println(io, "#> (figure below)")
        else
            context = (:limit => true, :compact => true, :displaysize => (20, 80), :module => sandbox)
            text = Base.invokelatest(sprint, show, "text/plain", value; context)
            foreach(line -> println(io, rstrip("#> $line")), eachsplit(text, '\n'))
        end
    end
    return String(take!(io))
end

"""
Generate `docs/src/index.md` from `README.md`, rewriting links into the repository.

The first `evaluate` Julia code blocks are run in order, in one module, and get their results as comments;
an error fails the build. Figures are saved as `docs/src/index-<n>.png` and placed below their block.
"""
function prepare_readme_index(
    mod::Module;
    root = pkgdir(mod),
    repo = "JuliaSpacePhysics/$(nameof(mod)).jl",
    evaluate::Integer = 1,
)
    src_dir = joinpath(root, "docs", "src")
    readme = _rewrite_readme_links(
        read(joinpath(root, "README.md"), String), src_dir, "https://github.com/$repo/blob/main"
    )
    sandbox = Module(:README)
    nfigs = 0
    block = r"^```julia\n(.*?)^```$"ms
    readme = replace(readme, block => function (m)
        figs = String[]
        code = _annotate(sandbox, String(match(block, m)[1])) do png
            push!(figs, "index-$(nfigs += 1).png")
            write(joinpath(src_dir, figs[end]), png)
        end
        return "```julia\n$code```" * join("\n\n![]($fig)" for fig in figs)
    end; count = evaluate)
    out = joinpath(src_dir, "index.md")
    write(out, "```@meta\nEditURL = \"../../README.md\"\n```\n\n", readme)
    return out
end

"Run `prepare_readme_index`, `makedocs`, and `deploydocs`; extra `kwargs...` forward to `makedocs`."
function build_docs(
    mod::Module;
    pages,
    repo = "JuliaSpacePhysics/$(nameof(mod)).jl",
    evaluate::Integer = 1,
    kwargs...,
)
    owner, pkg = split(repo, '/')
    DocMeta.setdocmeta!(mod, :DocTestSetup, :(using $(nameof(mod))); recursive = true)
    prepare_readme_index(mod; repo, evaluate)
    makedocs(;
        modules = [mod],
        sitename = "$(nameof(mod)).jl",
        format = Documenter.HTML(; canonical = "https://$owner.github.io/$pkg"),
        pages,
        kwargs...,
    )
    deploydocs(; repo = "github.com/$repo", push_preview = true)
    return nothing
end

end
