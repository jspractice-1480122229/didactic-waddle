# fuckinglisten: switch the default audio output on mumbles (PipeWire).
#
# Usage: fuckinglisten --TV | --USB | --JACK | --CRAP | --BT | --GM
#
# On the Intel card, HDMI (TV) and the analog outputs (headphone jack, built-in
# speakers) are mutually exclusive card profiles, so switching to --TV disables
# jack/speakers and vice versa. --USB, --BT and --GM are separate cards and leave
# them alone. --BT (Galaxy Buds Pro) and --GM (Google Mini) share one case that
# connects the device first if it isn't already.
# Each case also sets PipeWire's own default via pw-metadata so it matches the
# pactl default sink.
function fuckinglisten --description "Switch system audio output: --TV / --USB / --JACK / --CRAP (built-in speakers) / --BT (Galaxy Buds Pro) / --GM (Google Mini)"
    # Intel PCH card and its two sinks, plus the Logitech USB headset sink.
    set -l intel_card alsa_card.pci-0000_00_1f.3
    set -l intel_hdmi_sink alsa_output.pci-0000_00_1f.3.hdmi-stereo
    set -l intel_analog_sink alsa_output.pci-0000_00_1f.3.analog-stereo
    set -l usb_sink alsa_output.usb-Logitech_Logitech_USB_Headset-00.analog-stereo
    # Bluetooth devices; a bluez sink only exists while its device is connected.
    # --GM is the Google Mini, paired under the name "Shed speaker".
    set -l bt_buds_mac DC:CC:E6:18:80:E4
    set -l bt_buds_sink bluez_output.DC_CC_E6_18_80_E4.1
    set -l bt_gm_mac D4:F5:47:74:0D:92
    set -l bt_gm_sink bluez_output.D4_F5_47_74_0D_92.1

    switch "$argv[1]"
        case --TV
            # HDMI profile; analog output is unavailable while this is active.
            __fuckinglisten_set_profile $intel_card output:hdmi-stereo+input:analog-stereo
            sleep 1 # let the new profile's sink appear before selecting it
            pactl set-default-sink $intel_hdmi_sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$intel_hdmi_sink'"}'
            echo "Audio -> TV (HDMI). Headphone jack and built-in speakers are now disabled."
        case --JACK
            # Analog profile, headphone port.
            __fuckinglisten_set_profile $intel_card output:analog-stereo+input:analog-stereo
            sleep 1
            pactl set-sink-port $intel_analog_sink analog-output-headphones
            pactl set-default-sink $intel_analog_sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$intel_analog_sink'"}'
            echo "Audio -> headphone jack. TV HDMI is now disabled."
        case --CRAP
            # Analog profile, built-in speaker port.
            __fuckinglisten_set_profile $intel_card output:analog-stereo+input:analog-stereo
            sleep 1
            pactl set-sink-port $intel_analog_sink analog-output-speaker
            pactl set-default-sink $intel_analog_sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$intel_analog_sink'"}'
            echo "Audio -> built-in speakers. TV HDMI is now disabled."
        case --USB
            # Separate card: no profile change needed.
            pactl set-default-sink $usb_sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$usb_sink'"}'
            echo "Audio -> USB headset. (Doesn't touch TV/jack/speakers, separate card.)"
        case --BT --GM
            # Separate card; connect the device if needed, then wait for the sink to appear.
            set -l mac $bt_buds_mac
            set -l sink $bt_buds_sink
            set -l name "Galaxy Buds Pro"
            if test "$argv[1]" = --GM
                set mac $bt_gm_mac
                set sink $bt_gm_sink
                set name "Google Mini"
            end
            bluetoothctl connect $mac >/dev/null
            for i in (seq 10)
                pactl list short sinks | grep -q $sink; and break
                sleep 0.5
            end
            if not pactl list short sinks | grep -q $sink
                echo "Bluetooth sink for $name never appeared. Is it on and in range?"
                return 1
            end
            pactl set-default-sink $sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$sink'"}'
            echo "Audio -> $name. (Doesn't touch TV/jack/speakers, separate card.)"
        case '*'
            echo "Usage: fuckinglisten --TV | --USB | --JACK | --CRAP | --BT | --GM"
            return 1
    end
end

# Set a card profile by name via wpctl, which makes WirePlumber store it as the
# user's choice. pactl set-card-profile doesn't, so a hotplug (e.g. plugging in
# the TV) would restore a stale stored profile and yank the sink out from under
# playback. Fish autoloads this file when fuckinglisten is first called.
function __fuckinglisten_set_profile --argument-names card profile
    set -l id (pw-dump | jq -r --arg c $card '.[] | select(.info.props["device.name"] == $c) | .id')
    set -l index (pw-dump $id | jq -r --arg p $profile '.[0].info.params.EnumProfile[] | select(.name == $p) | .index')
    if test -z "$id" -o -z "$index"
        echo "Couldn't find profile $profile on $card; falling back to pactl (won't be remembered)."
        pactl set-card-profile $card $profile
        return
    end
    wpctl set-profile $id $index
end
