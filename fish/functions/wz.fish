function wz -d "Install/update Warzone2100 from source"
    cd "$HOME/src"; or return 1
    set -l wz_source "$HOME/src/warzone2100"

    if test -d $wz_source
        cd $wz_source; or return 1
        git remote update -p; or return 1
        git merge --ff-only '@{u}'; or return 1
        git submodule update --init --recursive; or return 1
    else
        git clone --recurse-submodules --depth 1 \
            https://github.com/Warzone2100/warzone2100 $wz_source; or return 1
        cd $wz_source; or return 1
    end

    set -l distro (wz_distro); or begin
        echo "wz: no dependency script for this distro" >&2
        return 1
    end
    sudo ./get-dependencies_linux.sh $distro build-all; or return 1

    mkdir -p build; or return 1
    cd build; or return 1
    cmake \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DCMAKE_INSTALL_PREFIX:PATH=/opt/warzone2100-latest \
        -GNinja ..; or return 1

    sudo cmake --build . --target install; or return 1
    cd
end
