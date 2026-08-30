.pragma library

// UI strings for the Auto-Hide Status Bar plugin.

var strings = {
  tooltipOn: "Status bar auto-hide: on — click for menu",
  tooltipOff: "Status bar auto-hide: off — click for menu",
  title: "AUTO-HIDE STATUS BAR",
  section: "SETTINGS",
  toggle: "Auto-hide status bar",
  statusOn: "On",
  statusOff: "Off",
  edgeLabel: "Show distance",
  edgeUnit: "px",
  edgeDesc: "How close to the status bar's edge the pointer must be to reveal it and keep it up.",
  graceLabel: "Hide delay",
  graceUnit: "ms",
  graceDesc: "How long the status bar stays after the pointer leaves before it hides.",
  showLabel: "Show delay",
  showUnit: "ms",
  showDesc: "How long the pointer must rest on the status bar's edge before it shows. 0 = immediately.",
  animSection: "ANIMATION",
  animToggle: "Animation",
  animToggleDesc: "Animate the bar gliding/fading when it hides and shows.",
  animStyle0: "Slide",
  animStyle1: "Slide + fade",
  animStyle2: "Fade",
  animLenLabel: "Duration",
  animUnit: "ms",
  shortcut: "Enter: on/off · Esc: close"
}

function pick(lang) {
  return strings
}