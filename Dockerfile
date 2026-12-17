FROM linuxserver/brave:1.101.66-ls152

# Brave runs on Xwayland instead of as a Wayland client. The Selkies 2.3.0 compositor doesn't keep a
# Wayland client's popups on the screen (selkies-project/selkies#721): submenus opened off-screen and
# a context menu near an edge was cut off. An X11 Brave places its own menus. The wrapper is changed,
# not BRAVE_CLI, so services that keep an older BRAVE_CLI get it too; BRAVE_CLI comes later on the
# command line, so --ozone-platform=wayland there switches back. The build fails if the base drops the line.
RUN grep -q -- '--ozone-platform=wayland' /usr/bin/wrapped-brave \
 && sed -i 's/--ozone-platform=wayland/--ozone-platform=x11/' /usr/bin/wrapped-brave \
 && ! grep -q -- '--ozone-platform=wayland' /usr/bin/wrapped-brave

# MAX_RES capped the Xvfb screen on older X11 bases; this Wayland base ignores it.
# 15-small-plan-resolution locks the desktop at 1920x1080 instead: on every plan, since
# Railway's 61 MiB /dev/shm can't hold a 4K screen's buffers (black page, 2 GB too).
ENV MAX_RES=3840x2160 RESOLUTION_LOCK_BELOW_MIB=always

# The Selkies 2.3 base (ls150+) has no nginx: Selkies serves the desktop itself, asking for
# CUSTOM_USER / PASSWORD (basic auth) on everything but its own GET /api/health, the template's
# healthcheck path. It listens on loopback :3002 here, behind railway-proxy on Railway's port, which
# relays it untouched and keeps answering the old /healthcheck path that services deployed from
# this repo still probe after an update.
ENV CUSTOM_PORT=3002 SELKIES_ADDR=127.0.0.1
COPY root/ /
RUN chmod +x /railway-gate.sh /custom-cont-init.d/15-small-plan-resolution /custom-services.d/drop-file-cache /custom-services.d/railway-proxy /usr/local/bin/drop-file-cache /usr/local/bin/railway-gate-server /usr/local/bin/railway-proxy

# Free plan (0.5 GB): serve a "needs 1 GB" page instead of starting the desktop (see railway-gate.sh).
# There the browser opens but every real page is OOM-killed ("Error code 9") while the deploy looks healthy.
ENTRYPOINT ["/railway-gate.sh"]
