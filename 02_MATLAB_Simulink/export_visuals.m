% Save as 02_MATLAB_Simulink/export_visuals.m and run in MATLAB R2024b
outDir = fullfile('..', '05_Results', 'waveforms');
if ~exist(outDir, 'dir'), mkdir(outDir); end

% 1. Export clean block diagram screenshot of PV_Inverter_ModelA.slx
load_system('PV_Inverter_ModelA');
print('-sPV_Inverter_ModelA', '-dpng', '-r300', fullfile(outDir, 'Simulink_ModelA_Architecture.png'));

% 2. Auto-locate one representative CSV per class in 04_Dataset/raw/
rawDir = fullfile('..', '04_Dataset', 'raw');
patterns = {
    '*class0*.csv', 'Class 0: Normal Grid-Connected Operation';
    '*class1*.csv', 'Class 1: Grid Voltage Sag (t = 0.50 - 1.10 s)';
    '*class2*.csv', 'Class 2: AC Current Sensor Bias (t = 0.50 - 1.10 s)';
    '*class3*.csv', 'Class 3: DC-Link Voltage Sensor Bias (t = 0.50 - 1.10 s)';
    '*class4*.csv', 'Class 4: Solar Irradiance Drop (t = 0.50 - 1.10 s)'
};

fig = figure('Position', [80, 60, 1300, 900], 'Color', 'w');
for k = 1:5
    matches = dir(fullfile(rawDir, patterns{k,1}));
    if isempty(matches), continue; end
    % Pick middle run from each class for a representative fault severity
    pick = matches(ceil(end/2));
    T = readtable(fullfile(rawDir, pick.name));
    
    % Left column: Macro system dynamics (V_dc and P_ac over 0.35s - 1.25s)
    subplot(5, 2, 2*k - 1);
    idx = T.time_s >= 0.35 & T.time_s <= 1.25;
    t = T.time_s(idx);
    
    yyaxis left
    plot(t, T.V_dc_V(idx), 'b-', 'LineWidth', 1.4);
    ylabel('V_{dc} (V)');
    v_mid = mean(T.V_dc_V(idx));
    v_span = max([max(abs(T.V_dc_V(idx) - v_mid))*1.3, 15]);
    ylim([v_mid - v_span, v_mid + v_span]);
    
    yyaxis right
    plot(t, T.P_ac_W(idx)/1000, 'Color', [0.85 0.33 0.10], 'LineWidth', 1.2);
    ylabel('P_{ac} (kW)');
    
    xline(0.50, '--k', 'LineWidth', 1.0);
    xline(1.10, '--k', 'LineWidth', 1.0);
    title([patterns{k,2} ' — Macro DC/Power'], 'FontSize', 9.5, 'FontWeight', 'bold');
    if k == 5, xlabel('Time (s)'); end
    grid on;
    
    % Right column: Zoomed 50 Hz AC waveform around fault inception (0.44s - 0.58s)
    subplot(5, 2, 2*k);
    idx_z = T.time_s >= 0.44 & T.time_s <= 0.58;
    tz = T.time_s(idx_z);
    plot(tz, T.I_grid_a_A(idx_z), 'r-', 'LineWidth', 1.3);
    xline(0.50, '--k', 'Fault Inception', 'LabelVerticalAlignment', 'bottom', 'FontSize', 8);
    ylabel('I_{grid,a} (A)');
    title([patterns{k,2} ' — Phase-A Current Zoom'], 'FontSize', 9.5, 'FontWeight', 'bold');
    if k == 5, xlabel('Time (s)'); end
    grid on;
end

sgtitle('12 kWp Three-Phase PV Inverter: Macro Dynamics & Zoomed AC Fault Signatures', 'FontSize', 12, 'FontWeight', 'bold');
exportgraphics(fig, fullfile(outDir, 'Fault_Waveforms_Comparison.png'), 'Resolution', 300);
disp('Successfully exported clean 5-class waveform comparison!');