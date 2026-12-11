%% RUN_SIMULATIONS Executes closed-loop validation scenarios on Model A
% Compatible with MATLAB R2024b (v24.2)

clc; close all;
scriptDir = fileparts(mfilename('fullpath'));
addpath(fullfile(scriptDir, 'functions'));

modelName = 'AI_Assisted_PV_Inverter';
if ~exist(fullfile(scriptDir, [modelName '.slx']), 'file')
    run(fullfile(scriptDir, 'build_pv_inverter_model.m'));
end
load_system(fullfile(scriptDir, [modelName '.slx']));

%% Scenario 1: Normal Operation (Class 0, STC)
params = init_system_params();
params.fault_class = 0;
assignin('base', 'params', params);

fprintf('Simulating Scenario 1: Normal Operation (Class 0)...\n');
simOut0 = sim(modelName);
log0 = simOut0.sim_dataset_log;
t0   = (0:size(log0,1)-1)' * params.T_s;

%% Scenario 2: Grid Voltage Sag (Class 1, 30% sag from t = 0.8s to 1.2s)
params.fault_class = 1;
params.sag_factor  = 0.70;
params.fault_start = 0.80;
params.fault_end   = 1.20;
assignin('base', 'params', params);

fprintf('Simulating Scenario 2: Grid Voltage Sag (Class 1)...\n');
simOut1 = sim(modelName);
log1 = simOut1.sim_dataset_log;
t1   = (0:size(log1,1)-1)' * params.T_s;

%% Plot Closed-Loop Performance & Fault Response
fig = figure('Name', 'PV Inverter Closed-Loop & Fault Validation', 'Position', [100, 100, 1100, 750]);

subplot(4,1,1);
plot(t1, log1(:,3)/1000, 'b', 'LineWidth', 1.4); hold on;
plot(t1, log1(:,18)/1000, 'r--', 'LineWidth', 1.4);
ylabel('Power [kW]'); legend('P_{PV} (MPPT)', 'P_{AC} (Grid)');
title('12 kWp Three-Phase PV Inverter Closed-Loop & Grid Sag Response');
grid on;

subplot(4,1,2);
plot(t1, log1(:,5), 'k', 'LineWidth', 1.4); yline(700, 'g--');
ylabel('V_{DC} [V]'); legend('V_{DC} Measured', 'V_{DC} Ref (700 V)');
grid on;

subplot(4,1,3);
plot(t1, log1(:,6), 'LineWidth', 1.0);
ylabel('V_{grid,a} [V]'); title('Grid Phase-A Voltage (30% Sag at 0.8 - 1.2 s)');
grid on;

subplot(4,1,4);
plot(t1, log1(:,9), 'LineWidth', 1.0);
ylabel('I_{grid,a} [A]'); xlabel('Time [s]');
title('Grid Phase-A Current (Active Power Current Boost During Sag)');
grid on;

outPlotDir = fullfile(fileparts(scriptDir), '05_Results', 'waveforms');
if ~exist(outPlotDir, 'dir'), mkdir(outPlotDir); end
saveas(fig, fullfile(outPlotDir, 'ModelA_Validation_Waveforms.png'));
fprintf('Saved validation waveforms to: %s\n', outPlotDir);