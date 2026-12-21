const slots = [];
let inVehicle = false;
let timers = [];

function toggle(selector, show) {
    const el = $(selector);
    if (el.data("shown") === show) return;
    el.data("shown", show);
    el.stop(true, true)[show ? "fadeIn" : "fadeOut"](500);
}

function fill(id, value) {
    $(`#${id} .hud-fill`).css("height", value + "%");
}

function later(fn, ms) {
    timers.push(setTimeout(fn, ms));
}

function updateSpeedo(speed) {
    const zeros = "0".repeat(Math.max(0, 3 - String(speed).length));
    $("#hud-speedo").html(`<span style="opacity:0.5">${zeros}</span>${speed}`);
}

function animateSpeedo(show) {
    timers.forEach(clearTimeout);
    timers = [];
    if (show) {
        later(() => {
            $(".hud-animdisplay1").css("opacity", "1");
            $(".hud-speedometer").css("bottom", "9.219vw");
        }, 100);
        later(() => {
            $(".hud-animdisplay2").css("opacity", "1");
            $("#hud-seatbelt, .hud-speed-container").css("top", "3.469vw");
        }, 380);
    } else {
        $(".hud-animdisplay2").css("opacity", "0");
        $("#hud-seatbelt, .hud-speed-container").css("top", "2.469vw");
        later(() => {
            $(".hud-animdisplay1").css("opacity", "0");
            $(".hud-speedometer").css("bottom", "7vw");
        }, 280);
    }
}

$(function () {
    $("#nos, #engine, #stamina, #stress, #armed").hide().data("shown", false);
    $("#pursuit, #harness, #parachute, #dev").data("shown", false);
    for (let i = 0; i < 15; i++) {
        const el = $("<div class='hud-speed-slot'></div>").appendTo(".hud-speed-container");
        slots.push({ el, limit: 3.2 + i * 0.75 });
    }
});

window.addEventListener("message", ({ data: d }) => {
    switch (d.action) {
        case "Speedometer": {
            const show = !!d.opacity;
            if (show !== inVehicle) {
                inVehicle = show;
                animateSpeedo(show);
                toggle("#engine", show);
                if (!show) {
                    toggle("#pursuit", false);
                    toggle("#harness", false);
                }
            }
            if (!show) return;
            document.documentElement.style.setProperty("--fuel", d.Fuel + "%");
            updateSpeedo(d.Speed);
            $("#hud-gear-type").text(d.Gear);
            $("#hud-seatbelt").css("visibility", d.HasBelt ? "visible" : "hidden");
            const rpm = d.EngineSpeed * 15;
            slots.forEach(({ el, limit }, i) => {
                const on = rpm >= limit;
                el.css({ opacity: on ? 1 : 0.25, "background-color": on && i >= 12 ? "#1e4dfa" : "#ECECEC" });
            });
            fill("engine", d.Damage);
            toggle("#pursuit", !!d.Pursuit.Has);
            fill("pursuit", d.Pursuit.Mode);
            toggle("#harness", !!d.Harness);
            break;
        }
        case "SeatBelt":
            $("#hud-seatbelt").css({
                opacity: d.SeatBelt ? "1" : "",
                "animation-name": d.SeatBelt ? "none" : "seatbelt"
            });
            break;
        case "UpdateNitrous":
            fill("nos", d.NitroActive ? (d.NitroLevel || 0) : 0);
            toggle("#nos", !!d.NitroActive);
            break;
        case "UpdateInfo":
            $("body").css("opacity", d.Display ? "1" : "0");
            if (!d.Display) return;
            ["health", "armor", "hunger", "thirst"].forEach((id) => {
                const value = d[id[0].toUpperCase() + id.slice(1)];
                fill(id, value);
                $(`#${id} .hud-icon`).css("opacity", value ? "1" : "0.5");
            });
            fill("stamina", d.Oxygen);
            toggle("#stamina", d.Oxygen < 100);
            fill("stress", d.Stress);
            toggle("#stress", d.Stress > 0);
            toggle("#armed", !!d.SelectWeapon);
            toggle("#dev", !!d.DevMode);
            toggle("#parachute", d.Parachute !== -1);
            $("#parachute .hud-grad")
                .toggleClass("active", d.Parachute === 2)
                .toggleClass("alert", d.Parachute !== -1 && d.Parachute !== 2);
            $("#parachute .hud-fill").css("height", "100%");
            $("#health .hud-grad").toggleClass("alert", !!d.Dead);
            break;
        case "UpdateVoiceRange":
            fill("mic", d.VoiceRange == 1 ? 25 : d.VoiceRange == 2 ? 50 : 100);
            break;
        case "UpdateVoice": {
            const v = d.VoiceActivity || {};
            $("#mic .hud-grad")
                .toggleClass("active", !!v.talking && !v.usingRadio)
                .toggleClass("alert", !!v.usingRadio);
            break;
        }
    }
});
