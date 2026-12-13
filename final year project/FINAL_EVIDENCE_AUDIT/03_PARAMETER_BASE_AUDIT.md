# Virtual Inertia and Parameter-Base Audit

- README J = 154.81 kg*m^2; common-basis calculation J = 773.98 kg*m^2.
- README and script text identify J for a Synchronverter-style swing equation, but the 773.98 value and parameter provenance are not directly resolved.
- Formula `J = 2 H S_base / omega_n^2` gives H=5 s, S_base=11 MVA at 60 Hz.
- The existing VSG script says `J = 2*H*Srated/wn^2`, while H/D sweeps and results use implementation-specific in-memory parameters.
[FAIL] Physical correctness of J is unresolved. It must not be described as verified physical inertia.
[WARNING] Transformer, filter, converter rating, and grid-impedance equivalence require MATLAB model/workspace inspection.
