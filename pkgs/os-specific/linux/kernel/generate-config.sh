# shellcheck shell=bash
# The configfile derivation supplies the build variables and toolchain flags.
# shellcheck disable=SC2154

makeFlags+=(O="$buildRoot" ARCH="$kernelArch")
make "${makeFlags[@]}" NIXPKGS_DEFCONFIG="$defconfig" nixpkgs_baseconfig

# merge_config.sh would create an empty file if the base were missing.
if [[ ! -f $buildRoot/.config ]]; then
    echo "The $defconfig target did not produce a kernel configuration" >&2
    exit 1
fi

# Keep the merged defconfig available before applying any defaults.
KCONFIG_CONFIG="$mergedConfig" scripts/kconfig/merge_config.sh -m -Q \
    "$buildRoot/.config" "$configFragment"
cp "$mergedConfig" "$buildRoot/.config"

if [[ -n $autoModules ]]; then
    if [[ -n $preferBuiltin ]]; then
        export PREFER_BUILTIN=1
    fi
    make "${makeFlags[@]}" nixpkgs_modulesconfig
    # Module preferences may override the architecture, but explicit Nix
    # settings always take precedence.
    scripts/kconfig/merge_config.sh -m -Q -O "$buildRoot" \
        "$mergedConfig" "$buildRoot/modules.config" "$configFragment"
fi
make "${makeFlags[@]}" olddefconfig

# Check only the settings requested by Nix. Kconfig may drop a symbol
# entirely when dependencies are missing, or select a different value.
awk -v optional="$optionalSymbols" -v ignore="$ignoreConfigErrors" '
    BEGIN {
        split(optional, names)
        for (i in names)
            warn[names[i]] = 1
    }
    /^CONFIG_[a-zA-Z0-9_]+=/ || /^# CONFIG_[a-zA-Z0-9_]+ is not set$/ {
        name = $0
        sub(/^(# )?CONFIG_/, "", name)
        sub(/[= ].*/, "", name)
        if (FILENAME == ARGV[1]) {
            actual[name] = $0
        } else if (actual[name] != $0) {
            level = "warning"
            if (!ignore && !(name in warn)) {
                level = "error"
                failed = 1
            }
            printf "%s: requested %s, got %s\n", level, $0, actual[name] ? actual[name] : "no setting"
        }
    }
    END { exit failed }
' "$buildRoot/.config" "$configFragment" >&2
