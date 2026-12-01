function wz_distro -d "Map /etc/os-release to a get-dependencies_linux.sh distro name"
    set -l ids (string match -r '^ID(_LIKE)?=.*' < /etc/os-release | string replace -r '^ID(_LIKE)?=' '' | string trim -c '"' | string split ' ')
    for id in $ids
        switch $id
            case ubuntu debian fedora alpine gentoo opensuse-tumbleweed
                echo $id; return 0
            case arch
                echo archlinux; return 0
            case raspbian
                echo raspberrypios; return 0
        end
    end
    return 1
end
