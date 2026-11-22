#!/usr/bin/env python3
"""Generate nls-bard-audio keymap deltas from a firmware's stock keymaps.
Additive only: adds audio commands to the _NLSBR20 (NLS eReader) model on free
chords; never touches existing bindings (SwitchBrailleGrade/Space+G stays put).
Usage: gen-keymaps.py STOCK_KEYMAP_DIR OUT_DIR
"""
import sys, os, re, xml.dom.minidom
def model_bounds(L):
    i0=next(i for i,l in enumerate(L) if '<model id="_NLSBR20">' in l)
    i1=next(i for i in range(i0+1,len(L)) if '</model>' in L[i])
    return i0,i1
def add(L, ctx, cmds, create=False):
    i0,i1=model_bounds(L)
    o=None
    for i in range(i0,i1):
        if f'<context id="{ctx}">' in L[i]: o=i; break
    if o is None:
        if not create: raise SystemExit(f"context {ctx} not found")
        L[i1:i1]=[f'\t\t<context id="{ctx}">']+cmds+['\t\t</context>']; return L
    c=next(i for i in range(o+1,i1) if '</context>' in L[i]); L[c:c]=cmds; return L
def load(d,n): return open(os.path.join(d,f"keymap_{n}.xml"),encoding='utf-8').read().split('\n')
def save(d,n,L):
    p=os.path.join(d,f"keymap_{n}.xml"); open(p,'w',encoding='utf-8').write('\n'.join(L)); xml.dom.minidom.parse(p)
src,out=sys.argv[1],sys.argv[2]; os.makedirs(out,exist_ok=True)
# content_reader: PlayDocument (read-to-end/TTS) + StopPlayback on free chords
cr=load(src,'content_reader')
cr=add(cr,'ContentReaderBaseApp',[
 '\t\t\t<command id="PlayDocument" shortcut="Dots12489" label="Enter+F" />',
 '\t\t\t<command id="StopPlayback" shortcut="Dots1489" label="Enter+C" />'])
save(out,'content_reader',cr)
# ui_toolbox: AudioPlayingContainer PlayPause + DocumentReaderPrompt rewind/FF + text/audio switch
ui=load(src,'ui_toolbox')
ui=add(ui,'DocumentReaderPrompt',[
 '\t\t\t<command id="FastForwardSinglePress" shortcut="Advance" label=""/>',
 '\t\t\t<command id="RewindSinglePress" shortcut="Back" label=""/>',
 '\t\t\t<command id="FastForwardHold" shortcut="Advance" label="" state="held"/>',
 '\t\t\t<command id="RewindHold" shortcut="Back" label="" state="held"/>',
 '\t\t\t<command id="FastForwardHoldRelease" shortcut="Advance" label="" state="held-release"/>',
 '\t\t\t<command id="RewindHoldRelease" shortcut="Back" label="" state="held-release"/>',
 '\t\t\t<command id="LoopModeMenu" shortcut="Dots23569" label="Space+Dots2356"/>'])
ui=add(ui,'AudioPlayingContainer',[
 '\t\t\t<command id="PlayPause" shortcut="Dots12489" label="Enter+F" />'],create=True)
save(out,'ui_toolbox',ui)
print("generated keymap deltas in",out)
