# Adds nls-bard-audio's audio commands to a stock keymap, in the eReader
# (_NLSBR20) model only. Additive: existing bindings are never changed.
#
#   awk -v keymap=content_reader -f keymap.awk keymap_content_reader.xml > out
#
# keymap is content_reader or ui_toolbox. Each command goes before the closing
# tag of its context. A context marked "create" that the model lacks is added
# before </model>. Exits 1, with no guarantee about the output, when the model
# or a context to extend is missing.

function want(ctx, create, cmds) {
    order[++n] = ctx
    lines[ctx] = cmds
    creates[ctx] = create
}

BEGIN {
    if (keymap == "content_reader") {
        want("ContentReaderBaseApp", 0,
            "\t\t\t<command id=\"PlayDocument\" shortcut=\"Dots12489\" label=\"Enter+F\" />\n" \
            "\t\t\t<command id=\"StopPlayback\" shortcut=\"Dots1489\" label=\"Enter+C\" />")
    } else if (keymap == "ui_toolbox") {
        want("DocumentReaderPrompt", 0,
            "\t\t\t<command id=\"FastForwardSinglePress\" shortcut=\"Advance\" label=\"\"/>\n" \
            "\t\t\t<command id=\"RewindSinglePress\" shortcut=\"Back\" label=\"\"/>\n" \
            "\t\t\t<command id=\"FastForwardHold\" shortcut=\"Advance\" label=\"\" state=\"held\"/>\n" \
            "\t\t\t<command id=\"RewindHold\" shortcut=\"Back\" label=\"\" state=\"held\"/>\n" \
            "\t\t\t<command id=\"FastForwardHoldRelease\" shortcut=\"Advance\" label=\"\" state=\"held-release\"/>\n" \
            "\t\t\t<command id=\"RewindHoldRelease\" shortcut=\"Back\" label=\"\" state=\"held-release\"/>\n" \
            "\t\t\t<command id=\"LoopModeMenu\" shortcut=\"Dots23569\" label=\"Space+Dots2356\"/>")
        want("AudioPlayingContainer", 1,
            "\t\t\t<command id=\"PlayPause\" shortcut=\"Dots12489\" label=\"Enter+F\" />")
    } else {
        print "keymap.awk: unknown keymap " keymap > "/dev/stderr"
        failed = 1
        exit 1
    }
}

# state: 0 before the model, 1 inside it, 2 after it.
state == 0 && index($0, "<model id=\"_NLSBR20\">") { state = 1; print; next }

state == 1 && index($0, "</model>") {
    for (i = 1; i <= n; i++)
        if (creates[order[i]] && !done[order[i]]) {
            print "\t\t<context id=\"" order[i] "\">"
            print lines[order[i]]
            print "\t\t</context>"
            done[order[i]] = 1
        }
    state = 2; print; next
}

state == 1 && current == "" {
    for (i = 1; i <= n; i++)
        if (!done[order[i]] && index($0, "<context id=\"" order[i] "\">")) {
            current = order[i]
            break
        }
    print; next
}

state == 1 && current != "" && index($0, "</context>") {
    print lines[current]
    done[current] = 1
    current = ""
    print; next
}

{ print }

END {
    if (failed) exit 1
    if (state != 2) { print "keymap.awk: no _NLSBR20 model" > "/dev/stderr"; exit 1 }
    for (i = 1; i <= n; i++)
        if (!done[order[i]]) { print "keymap.awk: no context " order[i] > "/dev/stderr"; exit 1 }
}
