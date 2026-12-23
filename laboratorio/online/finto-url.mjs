// Il poco di «node:url» e di «process» che serve ai controlli del gioco per girare nel browser.
globalThis.process ||= { argv: [] };
export const pathToFileURL = () => ({ href: '' });
