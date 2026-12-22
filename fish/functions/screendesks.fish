function screendesks --description 'Per-screen virtual desktops: true, false or status'
    set -l usage "screendesks - should each screen switch virtual desktops on its own?

  screendesks true     each screen switches separately
  screendesks false    all screens switch together
  screendesks status   show the current setting (default)
  screendesks -h       show this help"

    if test (count $argv) -gt 1
        echo "$usage" >&2
        return 2
    end

    switch "$argv[1]"
        case true false
            kwriteconfig6 --file kwinrc --group Windows --key PerOutputVirtualDesktops $argv[1]
            and qdbus6 org.kde.KWin /KWin reconfigure
            and echo "Per-screen desktops: $argv[1]"
        case '' status
            echo "Per-screen desktops: "(kreadconfig6 --file kwinrc --group Windows --key PerOutputVirtualDesktops --default false)
        case -h --help help
            echo "$usage"
        case '*'
            echo "$usage" >&2
            return 2
    end
end
