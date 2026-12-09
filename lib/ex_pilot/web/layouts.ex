defmodule ExPilot.Web.Layouts do
  @moduledoc false

  use Phoenix.Component

  alias ExPilot.Web.Assets

  @draw_files ~w(core.js volume.js surface.js parallax.js screen.js iso.js oblique.js mode7.js first_person.js draw.js)

  def root(assigns) do
    assigns = assign(assigns, :draw_files, @draw_files)

    ~H"""
    <!DOCTYPE html>
    <html lang="en">
      <head>
        <meta charset="utf-8" />
        <meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover, user-scalable=no" />
        <meta name="csrf-token" content={Plug.CSRFProtection.get_csrf_token()} />
        <meta name="theme-color" content="#05060f" />
        <meta name="apple-mobile-web-app-capable" content="yes" />
        <meta name="mobile-web-app-capable" content="yes" />
        <meta name="apple-mobile-web-app-status-bar-style" content="black-translucent" />
        <meta name="apple-mobile-web-app-title" content="ExPilot" />
        <link rel="manifest" href="/manifest.webmanifest" />
        <link rel="apple-touch-icon" href="/icon.png" />
        <title>ExPilot</title>
        <link rel="stylesheet" href={Assets.path(:ex_pilot, "expilot.css")} />
        <script src={Assets.path(:phoenix, "phoenix.min.js", at: "/vendor")}></script>
        <script src={Assets.path(:phoenix_live_view, "phoenix_live_view.min.js", at: "/vendor")}></script>
        <script src={Assets.path(:gamepad, "gamepad.js")}></script>
        <script :for={file <- @draw_files} src={Assets.path(:cauldron_2d_net, "draw/" <> file)}></script>
        <script src={Assets.path(:cauldron_2d_net, "cauldron.js")}></script>
        <script src={Assets.path(:ex_pilot, "expilot.js")}></script>
        <script>document.documentElement.classList.toggle("touch", ExPilot.touch());</script>
      </head>
      <body>
        {@inner_content}
        <script>
          window.addEventListener("DOMContentLoaded", function () {
            var csrf = document.querySelector("meta[name='csrf-token']").getAttribute("content");
            var hooks = {};
            hooks.Arena = {
              mounted: function () {
                var el = this.el;
                var hook = this;
                var touch = ExPilot.touch();
                document.documentElement.classList.toggle("touch", touch);
                if (touch) ExPilot.touchPage(el);
                var options = {
                  socketUrl: "/socket",
                  socketParams: { token: el.dataset.token, kind: touch ? "touch" : "web" },
                  topic: "arena:" + el.dataset.arena,
                  params: Object.assign({ preset: el.dataset.preset }, el.dataset.team ? { team: el.dataset.team } : {}, el.dataset.spectate ? { spectate: el.dataset.spectate } : {}),
                  hud: el.querySelector(".hud"),
                  scale: touch ? ExPilot.touchTile() : parseInt(el.dataset.scale || "32", 10),
                  onOver: function (over) { hook.pushEvent("over", over); },
                  onGo: function (to, go) {
                    var places = { lobby: "/lobby", settings: "/settings", guide: "/guide", title: "/lobby", quit: "/lobby" };
                    if (to === "world") window.location.href = "/arena/" + encodeURIComponent(go.id);
                    else if (places[to]) window.location.href = places[to];
                  },
                  onError: function (reason) { hook.pushEvent("refused", { reason: reason }); },
                  onStats: function (stats) {
                    var meter = document.getElementById("meter");
                    if (meter) meter.textContent = stats.frames + " frames/s  " + stats.draws + " draws/s";
                  }
                };
                if (touch) {
                  options.fit = true;
                  options.touch = { zones: ExPilot.touchZones(el), tilt: ExPilot.touchTilt(el) };
                  options.audio = { rate: 22050, channels: 1 };
                }
                this.game = Cauldron.mount(el.querySelector("canvas"), options);
                if (touch) ExPilot.touchZoom(el, this.game);
                if (!touch) ExPilot.musicToggles(el.closest(".arena-page") || el, this.game);
                this.onMeterKey = function (event) {
                  var meter = document.getElementById("meter");
                  if (event.code === "KeyM" && meter && !event.repeat) meter.hidden = !meter.hidden;
                };
                window.addEventListener("keydown", this.onMeterKey);
              },
              destroyed: function () {
                window.removeEventListener("keydown", this.onMeterKey);
                ExPilot.leavePage();
                if (this.game) this.game.stop();
              }
            };
            hooks.Pad = {
              mounted: function () { this.reader = ExPilot.padCapture(this.el); },
              destroyed: function () { if (this.reader) this.reader.stop(); }
            };
            hooks.Tilt = {
              mounted: function () {
                var hook = this;
                this.el.addEventListener("change", function (event) {
                  if (event.target.name !== "tilt" || !event.target.checked) return;
                  ExPilot.askTilt().then(function (state) { hook.pushEvent("motion", { state: state }); });
                });
              }
            };
            var liveSocket = new LiveView.LiveSocket("/live", Phoenix.Socket, { hooks: hooks, params: { _csrf_token: csrf, kind: ExPilot.touch() ? "touch" : "web" } });
            liveSocket.connect();
            window.liveSocket = liveSocket;
          });
        </script>
      </body>
    </html>
    """
  end
end
