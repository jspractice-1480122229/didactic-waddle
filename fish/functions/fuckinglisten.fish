# fuckinglisten: switch the default audio output on mumbles (PipeWire).
#
# Usage: fuckinglisten --TV | --USB | --JACK | --CRAP
#
# On the Intel card, HDMI (TV) and the analog outputs (headphone jack, built-in
# speakers) are mutually exclusive card profiles, so switching to --TV disables
# jack/speakers and vice versa. --USB is a separate card and leaves them alone.
# Each case also sets PipeWire's own default via pw-metadata so it matches the
# pactl default sink.
function fuckinglisten --description "Switch system audio output: --TV / --USB / --JACK / --CRAP (built-in speakers)"
    # Intel PCH card and its two sinks, plus the Logitech USB headset sink.
    set -l intel_card alsa_card.pci-0000_00_1f.3
    set -l intel_hdmi_sink alsa_output.pci-0000_00_1f.3.hdmi-stereo
    set -l intel_analog_sink alsa_output.pci-0000_00_1f.3.analog-stereo
    set -l usb_sink alsa_output.usb-Logitech_Logitech_USB_Headset-00.analog-stereo

    switch "$argv[1]"
        case --TV
            # HDMI profile; analog output is unavailable while this is active.
            pactl set-card-profile $intel_card output:hdmi-stereo+input:analog-stereo
            sleep 1 # let the new profile's sink appear before selecting it
            pactl set-default-sink $intel_hdmi_sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$intel_hdmi_sink'"}'
            echo "Audio -> TV (HDMI). Headphone jack and built-in speakers are now disabled."
        case --JACK
            # Analog profile, headphone port.
            pactl set-card-profile $intel_card output:analog-stereo+input:analog-stereo
            sleep 1
            pactl set-sink-port $intel_analog_sink analog-output-headphones
            pactl set-default-sink $intel_analog_sink
            pw-metadata -n default 0 default.audio.sink '{"name":"'$intel_analog_sink'"}'
            echo "Audio -> headphone jack. TV HDMI is now disabled."
        case --CRAP
            # Analog profile, built-in speaker port.
            pactl set-card-profile $intel_card output:analog-stereo+input:analog-stereo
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
        case '*'
            echo "Usage: fuckinglisten --TV | --USB | --JACK | --CRAP"
            return 1
    end
end
