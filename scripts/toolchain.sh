# Repo-local Blood toolchain pinning. Source from scripts after setting ROOT.
BLOOD_VERSION="0.0.25"

if [ -n "${VEIN_BLOOD:-}" ]; then
    BLOOD="$VEIN_BLOOD"
elif [ -x "$ROOT/.toolchain/toolchains/v$BLOOD_VERSION/blood" ]; then
    BLOOD="$ROOT/.toolchain/toolchains/v$BLOOD_VERSION/blood"
elif [ -x "$HOME/.blood/toolchains/v$BLOOD_VERSION/blood" ]; then
    BLOOD="$HOME/.blood/toolchains/v$BLOOD_VERSION/blood"
else
    BLOOD="$ROOT/.toolchain/toolchains/v$BLOOD_VERSION/blood"
fi

ensure_blood() {
    if [ ! -x "$BLOOD" ]; then
        echo "Missing pinned Blood $BLOOD_VERSION toolchain ($BLOOD)." >&2
        echo "Run ./scripts/bootstrap.sh to install it." >&2
        return 1
    fi

    _bdir="$(dirname "$BLOOD")"
    if [ -n "${BLOOD_STD_STORE:-}" ]; then
        _store="$BLOOD_STD_STORE"
    elif [ -f "$_bdir/std-store/sysroot.k2" ]; then
        _store="$_bdir/std-store"
    else
        _store="$_bdir/../share/blood/std-store"
    fi

    if [ ! -f "$_store/sysroot.k2" ] || [ ! -d "$_store/k2-std" ]; then
        echo "Missing Blood $BLOOD_VERSION std-store beside $BLOOD." >&2
        echo "Run ./scripts/bootstrap.sh to reinstall it." >&2
        return 1
    fi

    export BLOOD_STD_STORE="$_store"
}
