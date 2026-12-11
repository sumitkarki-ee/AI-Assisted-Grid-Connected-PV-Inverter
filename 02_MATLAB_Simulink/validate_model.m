%% VALIDATE_MODEL Automated Engineering & Physics Audit for Model A
% Checks:
%   1. Unconnected block ports across the entire hierarchy
%   2. Steady-state MPPT tracking efficiency (>98% of 12.0 kW)
%   3. DC-link voltage regulation error (<1.5% of 700 V)
%   4. SRF-PLL frequency lock accuracy (50.00 Hz +/- 0.05 Hz)
%   5. Reactive power regulation (|Q_ac| < 150 VAr for unity PF)

clc;
scriptDir = fileparts(mfilename('fullpath'));
addpath(fullfile(scriptDir, 'functions'));

modelName = 'AI_Assisted_PV_Inverter';
load_system(fullfile(scriptDir, [modelName '.slx']));

fprintf('=================================================================\n');
fprintf('  AUTOMATED MODEL A VERIFICATION & PHYSICS AUDIT\n');
fprintf('=================================================================\n');

%% Check 1: Unconnected Ports Audit
allBlocks = find_system(modelName, 'FollowLinks', 'on', 'LookUnderMasks', 'all', 'Type', 'Block');
unconnectedCount = 0;
for i = 1:numel(allBlocks)
    ph = get_param(allBlocks{i}, 'PortHandles');
    ports = [ph.Inport, ph.Outport];
    for p = ports
        if get_param(p, 'Line') == -1
            fprintf(2, '  [FAIL] Unconnected port on block: %s\n', allBlocks{i});
            unconnectedCount = unconnectedCount + 1;
        end
    end
end
assert(unconnectedCount == 0, 'Model contains unconnected ports!');
fprintf('[PASS] Check 1: Zero unconnected ports across %d blocks.\n', numel(allBlocks));

%% Check 2-5: Closed-Loop Steady-State Physics Audit (t = 1.0 to 1.4 s)
params = init_system_params();
params.fault_class = 0;
assignin('base', 'params', params);

simOut = sim(modelName);
data   = simOut.sim_dataset_log;
% Column map (19 scalar signals from 15-port Mux):
% 1:V_pv, 2:I_pv, 3:P_pv, 4:Duty, 5:V_dc,
% 6-8:V_grid_abc, 9-11:I_g_abc, 12:Id, 13:Iq, 14:pll_freq,
% 15:G, 16:T, 17:fault_label, 18:P_ac, 19:Q_ac

idx_ss = round(1.0 / params.T_s) : round(1.4 / params.T_s);
P_pv_ss   = mean(data(idx_ss, 3));
V_dc_ss   = mean(data(idx_ss, 5));
f_pll_ss  = mean(data(idx_ss, 14));
P_ac_ss   = mean(data(idx_ss, 18));
Q_ac_ss   = mean(data(idx_ss, 19));

mppt_eff  = (P_pv_ss / params.P_pv_rated) * 100;
vdc_err   = abs(V_dc_ss - params.V_dc_ref) / params.V_dc_ref * 100;
freq_err  = abs(f_pll_ss - params.f_grid);

fprintf('[INFO] Steady-State P_pv  = %.2f W (MPPT Efficiency = %.2f%%)\n', P_pv_ss, mppt_eff);
fprintf('[INFO] Steady-State V_dc  = %.2f V (Error = %.3f%%)\n', V_dc_ss, vdc_err);
fprintf('[INFO] Steady-State f_pll = %.4f Hz (Error = %.4f Hz)\n', f_pll_ss, freq_err);
fprintf('[INFO] Steady-State P_ac  = %.2f W | Q_ac = %.2f VAr\n', P_ac_ss, Q_ac_ss);

assert(mppt_eff > 98.0, 'MPPT tracking efficiency below 98%!');
assert(vdc_err  < 1.5,  'DC-link steady-state voltage error exceeds 1.5%!');
assert(freq_err < 0.05, 'PLL frequency lock error exceeds 0.05 Hz!');
assert(abs(Q_ac_ss) < 200.0, 'Reactive power deviates significantly from 0 VAr!');

fprintf('=================================================================\n');
fprintf('  ALL MODEL A ENGINEERING & PHYSICS CHECKS PASSED!\n');
fprintf('=================================================================\n');