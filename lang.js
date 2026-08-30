.pragma library

// Tiny UI dictionary for the Auto-Hide Status Bar plugin.
// The same files run on every machine; the UI follows the installed system's
// locale: Swedish when $LANG starts with "sv", English otherwise.

var en = {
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

var sv = {
  tooltipOn: "Status bar auto-hide: på — klicka för meny",
  tooltipOff: "Status bar auto-hide: av — klicka för meny",
  title: "AUTO-HIDE STATUS BAR",
  section: "INSTÄLLNINGAR",
  toggle: "Auto-dölj status bar",
  statusOn: "På",
  statusOff: "Av",
  edgeLabel: "Visningsavstånd",
  edgeUnit: "px",
  edgeDesc: "Så nära kanten på status bar pekaren måste vara för att den ska visas och hållas kvar.",
  graceLabel: "Dölj-fördröjning",
  graceUnit: "ms",
  graceDesc: "Så länge status bar står kvar efter att pekaren lämnat innan den göms.",
  showLabel: "Visningsfördröjning",
  showUnit: "ms",
  showDesc: "Så länge pekaren måste vila mot kanten på status bar innan den visas. 0 = direkt.",
  animSection: "ANIMATION",
  animToggle: "Animation",
  animToggleDesc: "Animera barens gömning/visning med glid och/eller fade.",
  animStyle0: "Glid",
  animStyle1: "Glid + fade",
  animStyle2: "Fade",
  animLenLabel: "Längd",
  animUnit: "ms",
  shortcut: "Enter: av/på · Esc: stäng"
}

function pick(lang) {
  var code = String(lang || "en").toLowerCase()
  return code.indexOf("sv") === 0 ? sv : en
}