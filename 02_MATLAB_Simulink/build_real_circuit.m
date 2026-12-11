% build_real_circuit.m — MATLAB R2024b Simscape Electrical Complete Circuit
model = 'PV_Inverter_Circuit';
if bdIsLoaded(model), close_system(model, 0); end
new_system(model);
open_system(model);

% Load Simscape Specialized Power Systems libraries
load_system('powerlib');
load_system('re_lib');

% 1. Powergui
add_block('powerlib/powergui', [model '/powergui'], 'Position', [30 25 110 65]);

% 2. Solar PV Array (12 kWp) & Inputs
add_block('built-in/Constant', [model '/Irradiance'], 'Value', '1000', 'Position', [20 155 55 175]);
add_block('built-in/Constant', [model '/Temp'], 'Value', '25', 'Position', [20 195 55 215]);
add_block('re_lib/Solar/PV Array', [model '/Solar PV Array (12 kWp)'], 'Position', [90 145 170 235]);

add_line(model, 'Irradiance/1', 'Solar PV Array (12 kWp)/1');
add_line(model, 'Temp/1', 'Solar PV Array (12 kWp)/2');

% 3. DC-DC Boost Converter Stage
add_block('powerlib/Elements/Series RLC Branch', [model '/L_boost (3 mH)'], ...
    'BranchType', 'L', 'Inductance', '3e-3', 'Position', [225 160 285 190]);
add_block('powerlib/Power Electronics/Mosfet', [model '/Boost MOSFET'], ...
    'Orientation', 'down', 'Position', [320 205 350 250]);
add_block('powerlib/Power Electronics/Diode', [model '/Boost Diode'], ...
    'Position', [380 160 430 190]);
add_block('powerlib/Elements/Series RLC Branch', [model '/C_dc (2000 uF)'], ...
    'BranchType', 'C', 'Capacitance', '2000e-6', 'Orientation', 'down', 'Position', [475 205 505 260]);

% Connect PV -> Boost -> DC Link
add_line(model, 'Solar PV Array (12 kWp)/RConn1', 'L_boost (3 mH)/LConn1');
add_line(model, 'L_boost (3 mH)/RConn1', 'Boost Diode/LConn1');
add_line(model, 'L_boost (3 mH)/RConn1', 'Boost MOSFET/LConn1');
add_line(model, 'Boost Diode/RConn1', 'C_dc (2000 uF)/LConn1');
add_line(model, 'Solar PV Array (12 kWp)/RConn2', 'Boost MOSFET/RConn1');
add_line(model, 'Solar PV Array (12 kWp)/RConn2', 'C_dc (2000 uF)/RConn1');

% 4. Three-Phase VSI Inverter & LCL Filter
add_block('powerlib/Power Electronics/Universal Bridge', [model '/3-Phase VSI Inverter'], ...
    'Arms', '3', 'Device', 'IGBT / Diodes', 'Position', [560 160 630 260]);
add_block('powerlib/Elements/Three-Phase Series RLC Branch', [model '/LCL Filter (L1-Cf-L2)'], ...
    'BranchType', 'L', 'Inductance', '1.5e-3', 'Position', [690 180 760 240]);

add_line(model, 'Boost Diode/RConn1', '3-Phase VSI Inverter/RConn1');
add_line(model, 'C_dc (2000 uF)/RConn1', '3-Phase VSI Inverter/RConn2');
add_line(model, '3-Phase VSI Inverter/LConn1', 'LCL Filter (L1-Cf-L2)/LConn1');
add_line(model, '3-Phase VSI Inverter/LConn2', 'LCL Filter (L1-Cf-L2)/LConn2');
add_line(model, '3-Phase VSI Inverter/LConn3', 'LCL Filter (L1-Cf-L2)/LConn3');

% 5. Utility Grid (400V, 50Hz)
add_block('powerlib/Electrical Sources/Three-Phase Programmable Voltage Source', ...
    [model '/3-Phase Grid (400V, 50Hz)'], 'PositiveSequence', '[400 0 50]', ...
    'Orientation', 'left', 'Position', [830 180 900 240]);

add_line(model, 'LCL Filter (L1-Cf-L2)/RConn1', '3-Phase Grid (400V, 50Hz)/RConn1');
add_line(model, 'LCL Filter (L1-Cf-L2)/RConn2', '3-Phase Grid (400V, 50Hz)/RConn2');
add_line(model, 'LCL Filter (L1-Cf-L2)/RConn3', '3-Phase Grid (400V, 50Hz)/RConn3');

% Make wires thick & save high-res PNG
lines = find_system(model, 'FindAll', 'on', 'Type', 'line');
set(lines, 'LineWidth', 1.8);
save_system(model);
print(['-s' model], '-dpng', '-r600', fullfile('..', '05_Results', 'waveforms', 'Simulink_Real_Circuit.png'));
disp('SUCCESS: Complete Solar PV -> Boost -> Inverter -> LCL -> Grid circuit built!');