"""Arguments for explicitly supplied compile and link resource directories."""

load("@rules_cc//cc/toolchains:args.bzl", "cc_args")
load("@rules_cc//cc/toolchains/impl:documented_api.bzl", "cc_args_list")

def resource_directory_args(name, compile_directory, link_directory):
    """Declare the compile and link resource directories.

    Args:
        name: Name of the stage-gated argument group.
        compile_directory: Resource directory belonging to the selected compiler, used to compile in
            stage0.
        link_directory: Label of an already assembled resource directory, used to link and, after
            stage0, to compile.
    """

    # After stage0, compiles name the assembled directory too, so compile and link flags agree on
    # -resource-dir. A tool that passes both to one driver invocation, such as meson through
    # rules_foreign_cc, may put the compile flags last, and Clang resolves repeated -resource-dir
    # options last-wins. The assembled directory inherits the compiler's include/ and share/, so
    # compiles see the same builtin headers.
    native.alias(
        name = name + "_compile_directory",
        actual = select({
            Label("//toolchain:runtimes_none"): compile_directory,
            "//conditions:default": link_directory,
        }),
    )

    cc_args(
        name = name + "_compile",
        actions = ["@rules_cc//cc/toolchains/actions:source_compile_actions"],
        # Keep this semantic for driver-independent consumers such as bindgen,
        # which cannot discover the selected compiler's adjacent resources.
        args = ["-resource-dir={directory}"],
        data = [name + "_compile_directory"],
        format = {"directory": name + "_compile_directory"},
    )

    cc_args(
        name = name + "_link",
        actions = ["@rules_cc//cc/toolchains/actions:link_actions"],
        # The joined form works with both Clang and clang-cl response files.
        args = ["-resource-dir={directory}"],
        data = [link_directory],
        format = {"directory": link_directory},
    )

    # Stage0 builds runtime libraries consumed by //runtimes:resource_directory
    # (including compiler-rt builtins), so it must not depend on that tree.
    # Later stages share the directory policy across ABIs, independently of
    # whether their rtlib arguments select compiler-rt; see //toolchain/runtimes:rtlib.
    cc_args_list(
        name = name,
        args = [name + "_compile"] + select({
            "@llvm//toolchain:runtimes_none": [],
            "//conditions:default": [name + "_link"],
        }),
    )
