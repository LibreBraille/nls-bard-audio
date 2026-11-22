/*
 * NLS eReader BARD-audio enabler (LD_PRELOAD shim).
 * Forces the model/audio capability checks that gate audiobook playback:
 *   Capabilities::hasAudio() const                        -> true  (surfaces audio titles; content creation)
 *   AudioPlayer::hasActiveOutput()                        -> true  (bypasses "connect audio device")
 *   libaudioclient::DBusAudioServerProxy::hasActiveOutput()-> true  (underlying audioserver check)
 * The real model is left untouched so the braille UI keeps working.
 */
int _ZNK12Capabilities8hasAudioEv(void *self){ (void)self; return 1; }
int _ZN11AudioPlayer15hasActiveOutputEv(void *self){ (void)self; return 1; }
int _ZN14libaudioclient20DBusAudioServerProxy15hasActiveOutputEv(void *self){ (void)self; return 1; }
