.pragma library

function number(value) { return value !== null && value !== undefined && isFinite(Number(value)); }
function bytes(value) {
    if (!number(value) || Number(value) < 0) return "—";
    let size = Number(value), index = 0;
    const units = ["B", "KiB", "MiB", "GiB", "TiB"];
    while (size >= 1024 && index < units.length - 1) { size /= 1024; index++; }
    return size.toFixed(index === 0 ? 0 : 1) + " " + units[index];
}
function rate(value) { return number(value) && Number(value) >= 0 ? bytes(value) + "/s" : "—"; }
function percent(value) { return number(value) && Number(value) >= 0 ? (Number(value) * 100).toFixed(1) + "%" : "—"; }
function duration(value) {
    if (!number(value) || value < 0) return "—";
    const n = Math.floor(Number(value));
    if (n >= 86400) return Math.floor(n / 86400) + "d " + Math.floor(n % 86400 / 3600) + "h";
    if (n >= 3600) return Math.floor(n / 3600) + "h " + Math.floor(n % 3600 / 60) + "m";
    return Math.floor(n / 60) + "m " + n % 60 + "s";
}
function eta(value) { return !number(value) || value >= 8640000 ? "—" : duration(value); }
function decimal(value) { return number(value) && Number(value) >= 0 ? Number(value).toFixed(2) : "—"; }
function count(value) { return number(value) && value >= 0 ? String(value) : "—"; }
function date(value) { return number(value) && value > 0 ? new Date(value * 1000).toLocaleString() : "—"; }
function state(value) {
    const labels = {uploading:"Seeding · uploading", stalledUP:"Seeding · idle", queuedUP:"Queued for seeding", forcedUP:"Forced seeding", downloading:"Downloading", stalledDL:"Stalled download", metaDL:"Getting metadata", forcedMetaDL:"Forced metadata", forcedDL:"Forced download", queuedDL:"Queued download", pausedDL:"Stopped download", pausedUP:"Stopped seed", stoppedDL:"Stopped download", stoppedUP:"Stopped seed", checkingDL:"Checking download", checkingUP:"Checking seed", checkingResumeData:"Checking resume data", allocating:"Allocating space", moving:"Moving files", error:"Error", missingFiles:"Missing files", unknown:"Unknown"};
    return labels[value] || value || "Unknown";
}
function matches(row, filter) {
    const s = row.state || "";
    if (filter === "All") return true;
    if (filter === "Downloading") return ["downloading", "forcedDL", "metaDL", "forcedMetaDL", "stalledDL", "queuedDL"].indexOf(s) >= 0;
    if (filter === "Seeding") return ["uploading", "forcedUP", "stalledUP"].indexOf(s) >= 0;
    if (filter === "Uploading") return (row.upspeed || 0) > 0;
    if (filter === "Stopped") return /^(paused|stopped)/.test(s);
    if (filter === "Queued") return /^queued/.test(s);
    if (filter === "Errors") return ["error", "missingFiles", "unknown"].indexOf(s) >= 0;
    return true;
}
