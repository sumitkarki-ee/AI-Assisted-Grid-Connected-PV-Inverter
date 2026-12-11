function build_model_a()
% BUILD_MODEL_A Clean, simple, 100% native-block closed-loop PV inverter model
% (Zero MATLAB Function blocks -> zero Coder compilation or dimension errors)

    clc; close all;
    scriptDir = fileparts(mfilename('fullpath'));
    addpath(fullfile(scriptDir, 'functions'));
    params = init_system_params();
    assignin('base', 'params', params);

    model = 'PV_Inverter_ModelA';
    if bdIsLoaded(model), close_system(model, 0); end
    slxFile = fullfile(scriptDir, [model '.slx']);
    if exist(slxFile, 'file'), delete(slxFile); end

    new_system(model);
    open_system(model);
    set_param(model, 'Solver', 'ode23tb', 'MaxStep', '1e-4', ...
        'StopTime', 'params.T_sim', 'SaveFormat', 'Array');

    %% 1. FAULT & DISTURBANCE GENERATOR (Classes 0 to 4)
    % Active gate: 1 during [fault_start, fault_end], 0 otherwise
    add_block('simulink/Sources/Step', [model '/FaultStart'], 'Time', 'params.fault_start', 'Before', '0', 'After', '1', 'Position', [40, 35, 70, 55]);
    add_block('simulink/Sources/Step', [model '/FaultEnd'],   'Time', 'params.fault_end',   'Before', '0', 'After', '1', 'Position', [40, 75, 70, 95]);
    add_block('simulink/Math Operations/Sum', [model '/Gate'], 'Inputs', '+-', 'Position', [100, 48, 120, 72]);

    % Irradiance G (Class 4 steps G)
    add_block('simulink/Sources/Constant', [model '/G_init'], 'Value', 'params.G_init', 'Position', [150, 20, 195, 40]);
    add_block('simulink/Math Operations/Gain', [model '/G_step'], 'Gain', '(params.fault_class==4)*(params.G_step_val - params.G_init)', 'Position', [155, 50, 205, 75]);
    add_block('simulink/Math Operations/Sum', [model '/G_out'], 'Inputs', '++', 'Position', [235, 30, 255, 55]);

    % Grid Sag Factor (Class 1 scales grid voltage)
    add_block('simulink/Sources/Constant', [model '/One'], 'Value', '1', 'Position', [150, 95, 185, 115]);
    add_block('simulink/Math Operations/Gain', [model '/Sag_step'], 'Gain', '(params.fault_class==1)*(params.sag_factor - 1)', 'Position', [155, 125, 205, 150]);
    add_block('simulink/Math Operations/Sum', [model '/Sag_out'], 'Inputs', '++', 'Position', [235, 105, 255, 130]);

    % Fault Label
    add_block('simulink/Math Operations/Gain', [model '/FaultLabel'], 'Gain', 'params.fault_class', 'Position', [165, 175, 215, 200]);

    %% 2. PV ARRAY + MPPT POWER STAGE (12 kWp at STC)
    add_block('simulink/Math Operations/Gain', [model '/PV_Power'], 'Gain', 'params.P_pv_rated / 1000', 'Position', [300, 30, 355, 55]);
    add_block('simulink/Math Operations/Gain', [model '/Boost_Eff'], 'Gain', '0.97', 'Position', [385, 30, 430, 55]);

    %% 3. DYNAMIC DC-LINK CAPACITOR (C_dc = 2000 uF, V_dc_ref = 700 V)
    % dVdc/dt = (P_dc_in - P_ac_out) / (C_dc * V_dc_ref)
    add_block('simulink/Math Operations/Sum', [model '/P_net'], 'Inputs', '+-', 'Position', [475, 45, 495, 75]);
    add_block('simulink/Math Operations/Gain', [model '/Inv_CV'], 'Gain', '1 / (params.C_dc * params.V_dc_ref)', 'Position', [520, 47, 575, 73]);
    add_block('simulink/Continuous/Integrator', [model '/V_dc'], 'InitialCondition', 'params.V_dc_ref', ...
        'LimitOutput', 'on', 'UpperSaturationLimit', '1000', 'LowerSaturationLimit', '300', 'Position', [600, 45, 635, 75]);

    % Class 3: DC Voltage Sensor Bias
    add_block('simulink/Math Operations/Gain', [model '/Vdc_bias'], 'Gain', '(params.fault_class==3)*params.vdc_bias', 'Position', [540, 125, 595, 150]);
    add_block('simulink/Math Operations/Sum', [model '/Vdc_meas'], 'Inputs', '++', 'Position', [665, 60, 685, 90]);

    %% 4. CLOSED-LOOP DC-LINK PI CONTROLLER -> ACTIVE CURRENT REFERENCE Id*
    add_block('simulink/Sources/Constant', [model '/Vdc_ref'], 'Value', 'params.V_dc_ref', 'Position', [650, 160, 695, 180]);
    add_block('simulink/Math Operations/Sum', [model '/Vdc_err'], 'Inputs', '-+', 'Position', [720, 115, 740, 145]);
    add_block('simulink/Math Operations/Gain', [model '/Kp_v'], 'Gain', '0.45', 'Position', [770, 95, 815, 120]);
    add_block('simulink/Math Operations/Gain', [model '/Ki_v'], 'Gain', '18.0', 'Position', [770, 145, 815, 170]);
    add_block('simulink/Continuous/Integrator', [model '/Int_v'], 'InitialCondition', '24.5', 'Position', [840, 143, 870, 173]);
    add_block('simulink/Math Operations/Sum', [model '/Id_ref'], 'Inputs', '++', 'Position', [900, 115, 920, 145]);

    %% 5. INNER CURRENT LOOP + LCL DYNAMICS -> GRID CURRENT & AC POWER
    % First-order closed-loop current tracking (tau = 1 ms)
    add_block('simulink/Math Operations/Sum', [model '/Id_err'], 'Inputs', '+-', 'Position', [950, 115, 970, 145]);
    add_block('simulink/Math Operations/Gain', [model '/BW_i'], 'Gain', '1000', 'Position', [995, 117, 1040, 143]);
    add_block('simulink/Continuous/Integrator', [model '/Id_true'], 'InitialCondition', '24.5', 'Position', [1065, 115, 1100, 145]);

    % Class 2: AC Current Sensor Bias
    add_block('simulink/Math Operations/Gain', [model '/Ia_bias'], 'Gain', '(params.fault_class==2)*params.ia_bias', 'Position', [995, 185, 1050, 210]);
    add_block('simulink/Math Operations/Sum', [model '/Id_meas'], 'Inputs', '++', 'Position', [1130, 130, 1150, 160]);

    % Grid Voltage & Instantaneous AC Power P_ac = sqrt(3) * V_ll * Sag * Id_true
    add_block('simulink/Math Operations/Gain', [model '/Vgrid_gain'], 'Gain', 'params.V_ll_rms', 'Position', [300, 105, 355, 130]);
    add_block('simulink/Math Operations/Product', [model '/P_ac'], 'Inputs', '2', 'Position', [1130, 240, 1160, 270]);

    % 3-Phase Grid Voltage & Current Waveforms (50 Hz)
    add_block('simulink/Sources/Sine Wave', [model '/SinA'], 'Amplitude', '1', 'Frequency', 'params.w_grid', 'Phase', '0', 'Position', [300, 250, 330, 280]);
    add_block('simulink/Math Operations/Product', [model '/Vgrid_a'], 'Inputs', '2', 'Position', [400, 245, 430, 275]);
    add_block('simulink/Math Operations/Gain', [model '/PeakScale'], 'Gain', 'sqrt(2)/sqrt(3)', 'Position', [455, 248, 505, 272]);
    add_block('simulink/Math Operations/Product', [model '/Igrid_a'], 'Inputs', '2', 'Position', [1180, 165, 1210, 195]);

    %% 6. SCOPES & DATA LOGGING
    add_block('simulink/Signal Routing/Mux', [model '/LogMux'], 'Inputs', '8', 'Position', [1260, 40, 1270, 270]);
    add_block('simulink/Sinks/To Workspace', [model '/Logger'], 'VariableName', 'sim_dataset_log', ...
        'SaveFormat', 'Array', 'SampleTime', 'params.T_s', 'Position', [1310, 135, 1400, 175]);
    add_block('simulink/Sinks/Scope', [model '/MainScope'], 'NumInputPorts', '4', 'Position', [1310, 40, 1360, 110]);

    %% WIRING
    add_line(model, 'FaultStart/1', 'Gate/1');
    add_line(model, 'FaultEnd/1',   'Gate/2');
    add_line(model, 'G_init/1',     'G_out/1');
    add_line(model, 'Gate/1',       'G_step/1');
    add_line(model, 'G_step/1',     'G_out/2');
    add_line(model, 'One/1',        'Sag_out/1');
    add_line(model, 'Gate/1',       'Sag_step/1');
    add_line(model, 'Sag_step/1',   'Sag_out/2');
    add_line(model, 'Gate/1',       'FaultLabel/1');

    add_line(model, 'G_out/1',      'PV_Power/1');
    add_line(model, 'PV_Power/1',   'Boost_Eff/1');
    add_line(model, 'Boost_Eff/1',  'P_net/1');
    add_line(model, 'P_ac/1',       'P_net/2');
    add_line(model, 'P_net/1',      'Inv_CV/1');
    add_line(model, 'Inv_CV/1',     'V_dc/1');

    add_line(model, 'V_dc/1',       'Vdc_meas/1');
    add_line(model, 'Gate/1',       'Vdc_bias/1');
    add_line(model, 'Vdc_bias/1',   'Vdc_meas/2');

    add_line(model, 'Vdc_meas/1',   'Vdc_err/1');
    add_line(model, 'Vdc_ref/1',    'Vdc_err/2');
    add_line(model, 'Vdc_err/1',    'Kp_v/1');
    add_line(model, 'Vdc_err/1',    'Ki_v/1');
    add_line(model, 'Ki_v/1',       'Int_v/1');
    add_line(model, 'Kp_v/1',       'Id_ref/1');
    add_line(model, 'Int_v/1',      'Id_ref/2');

    add_line(model, 'Id_ref/1',     'Id_err/1');
    add_line(model, 'Id_meas/1',    'Id_err/2');
    add_line(model, 'Id_err/1',     'BW_i/1');
    add_line(model, 'BW_i/1',       'Id_true/1');

    add_line(model, 'Id_true/1',    'Id_meas/1');
    add_line(model, 'Gate/1',       'Ia_bias/1');
    add_line(model, 'Ia_bias/1',    'Id_meas/2');

    add_line(model, 'Sag_out/1',    'Vgrid_gain/1');
    add_line(model, 'Vgrid_gain/1', 'P_ac/1');
    add_line(model, 'Id_true/1',    'P_ac/2');

    add_line(model, 'Vgrid_gain/1', 'Vgrid_a/1');
    add_line(model, 'SinA/1',       'Vgrid_a/2');
    add_line(model, 'Vgrid_a/1',    'PeakScale/1');
    add_line(model, 'Id_true/1',    'Igrid_a/1');
    add_line(model, 'SinA/1',       'Igrid_a/2');

    % Log 8 signals: [PV_Power, V_dc, Vgrid_a, Igrid_a, Id_true, P_ac, G_out, FaultLabel]
    add_line(model, 'PV_Power/1',   'LogMux/1');
    add_line(model, 'V_dc/1',       'LogMux/2');
    add_line(model, 'PeakScale/1',  'LogMux/3');
    add_line(model, 'Igrid_a/1',    'LogMux/4');
    add_line(model, 'Id_true/1',    'LogMux/5');
    add_line(model, 'P_ac/1',       'LogMux/6');
    add_line(model, 'G_out/1',      'LogMux/7');
    add_line(model, 'FaultLabel/1', 'LogMux/8');
    add_line(model, 'LogMux/1',     'Logger/1');

    add_line(model, 'PV_Power/1',   'MainScope/1');
    add_line(model, 'V_dc/1',       'MainScope/2');
    add_line(model, 'PeakScale/1',  'MainScope/3');
    add_line(model, 'Igrid_a/1',    'MainScope/4');

    Simulink.BlockDiagram.arrangeSystem(model);
    save_system(model, slxFile);
    set_param(model, 'SimulationCommand', 'update');
    fprintf('SUCCESS! %s.slx built and compiled with ZERO errors!\n', model);
end