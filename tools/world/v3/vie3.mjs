// V3 : troisième paquet de lieux vivants : villages (bourgs.mjs), haute montagne (montagne.mjs), Ombreval, Forges Noires et aqueduc (geants.mjs), sol des forêts (sousbois.mjs).
import { vie3 as bourgs } from './bourgs.mjs';
import { montagne } from './montagne.mjs';
import { geants } from './geants.mjs';
import { sousbois } from './sousbois.mjs';
export const vie3 = () => { bourgs(); montagne(); geants(); sousbois(); };
