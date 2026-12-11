%% GENERATE_DATASET Runs multi-condition fault & disturbance simulations
% Exports independent, non-overlapping simulation runs to CSV files in:
%   ../04_Dataset/raw/
% Compatible with MATLAB R2024b (v24.2).

clc;
scriptDir = fileparts(mfilename('fullpath'));
addpath(fullfile(scriptDir, 'functions'));

model = 'PV_Inverter_ModelA';
if ~exist(fullfile(scriptDir, [model '.slx']), 'file')
    run(fullfile(scriptDir, 'build_model_a.m'));
end
load_system(fullfile(scriptDir, [model '.slx']));

rawDir = fullfile(fileparts(scriptDir), '04_Dataset', 'raw');
if ~exist(rawDir, 'dir'), mkdir(rawDir); end

%% Define Operating & Fault Sweep Matrix (45 Independent Simulation Runs)
irradiance_list = [400, 600, 800, 1000];   % [W/m^2]
sag_levels      = [0.55, 0.70, 0.85];      % Remaining grid voltage pu (Class 1)
ia_bias_levels  = [-5.0, 3.5, 6.0];        % Phase-A sensor bias [A] (Class 2)
vdc_bias_levels = [-40.0, 25.0, 50.0];     % DC-link sensor bias [V] (Class 3)
irrad_steps     = [300, 500, 750];         % Post-step irradiance [W/m^2] (Class 4)

run_id = 0;
manifest = {};

% --- Class 0: Normal Steady-State Operation across Irradiance Levels ---
for G = irradiance_list
    run_id = run_id + 1;
    p = init_system_params();
    p.G_init = G;
    p.fault_class = 0;
    manifest(end+1, :) = run_and_export(model, p, run_id, 'Normal', rawDir); %#ok<SAGROW>
end

% --- Class 1: Grid Voltage Sag across Irradiance & Sag Depths ---
for G = [600, 800, 1000]
    for sag = sag_levels
        run_id = run_id + 1;
        p = init_system_params();
        p.G_init = G;
        p.fault_class = 1;
        p.sag_factor = sag;
        p.fault_start = 0.50;
        p.fault_end   = 1.10;
        manifest(end+1, :) = run_and_export(model, p, run_id, 'GridSag', rawDir); %#ok<SAGROW>
    end
end

% --- Class 2: AC Current Sensor Bias ---
for G = [600, 800, 1000]
    for bias = ia_bias_levels
        run_id = run_id + 1;
        p = init_system_params();
        p.G_init = G;
        p.fault_class = 2;
        p.ia_bias = bias;
        p.fault_start = 0.50;
        p.fault_end   = 1.10;
        manifest(end+1, :) = run_and_export(model, p, run_id, 'CurrentSensorBias', rawDir); %#ok<SAGROW>
    end
end

% --- Class 3: DC-Link Voltage Sensor Bias ---
for G = [600, 800, 1000]
    for vbias = vdc_bias_levels
        run_id = run_id + 1;
        p = init_system_params();
        p.G_init = G;
        p.fault_class = 3;
        p.vdc_bias = vbias;
        p.fault_start = 0.50;
        p.fault_end   = 1.10;
        manifest(end+1, :) = run_and_export(model, p, run_id, 'VdcSensorBias', rawDir); %#ok<SAGROW>
    end
end

% --- Class 4: Environmental Irradiance Disturbance ---
for G = [800, 1000]
    for G2 = irrad_steps
        if G2 < G
            run_id = run_id + 1;
            p = init_system_params();
            p.G_init = G;
            p.G_step_val = G2;
            p.fault_class = 4;
            p.fault_start = 0.50;
            p.fault_end   = 1.10;
            manifest(end+1, :) = run_and_export(model, p, run_id, 'IrradianceStep', rawDir); %#ok<SAGROW>
        end
    end
end

%% Save Master Manifest CSV
manifestTbl = cell2table(manifest, 'VariableNames', {'run_id', 'scenario', 'fault_class', 'G_init', 'csv_file'});
writetable(manifestTbl, fullfile(fileparts(rawDir), 'dataset_manifest.csv'));
fprintf('\nDONE! Generated %d independent CSV runs in: %s\n', run_id, rawDir);

%% Helper Function to Simulate & Save One Run
function row = run_and_export(model, p, run_id, tag, outDir)
    assignin('base', 'params', p);
    simOut = sim(model);
    logData = simOut.sim_dataset_log;
    t = (0:size(logData, 1)-1)' * p.T_s;

    % Add realistic 0.5% sensor measurement noise to electrical channels
    rng(100 + run_id);
    logData(:, 2) = logData(:, 2) + 0.5 * randn(size(logData, 1), 1);  % V_dc noise
    logData(:, 3) = logData(:, 3) + 0.8 * randn(size(logData, 1), 1);  % V_grid_a noise
    logData(:, 4) = logData(:, 4) + 0.12 * randn(size(logData, 1), 1); % I_grid_a noise

    fullMat = [repmat(run_id, size(t)), t, logData];
    colNames = {'run_id', 'time_s', 'P_pv_W', 'V_dc_V', 'V_grid_a_V', ...
                'I_grid_a_A', 'I_d_A', 'P_ac_W', 'Irradiance_Wm2', 'fault_label'};
    tbl = array2table(fullMat, 'VariableNames', colNames);

    fname = sprintf('run_%02d_class%d_%s.csv', run_id, p.fault_class, tag);
    writetable(tbl, fullfile(outDir, fname));
    fprintf('  [%02d] Exported %-34s (%d rows)\n', run_id, fname, height(tbl));
    row = {run_id, tag, p.fault_class, p.G_init, fname};
end