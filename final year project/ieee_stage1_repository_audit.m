%% IEEE Stage 1 - Read-only repository and result audit
% Run this script from the root of BE---Final-year-project.
% This script DOES NOT run Simulink simulations or modify .slx files.
% It writes a text report and CSV copies of the current data-quality flags.

clc;
clearvars;
close all;

rootDir = fileparts(mfilename('fullpath'));
if isempty(rootDir)
    rootDir = pwd;
end
if ~isfile(fullfile(rootDir, 'README.md')) || ~isfolder(fullfile(rootDir, 'models'))
    error(['Run this script from the repository root, or save it in the repository root. ' ...
           'README.md and models/ were not both found in: %s'], rootDir);
end

outDir = fullfile(rootDir, 'audit', 'stage1');
if ~isfolder(outDir)
    mkdir(outDir);
end
reportFile = fullfile(outDir, 'stage1_repository_audit.txt');
report = {};
addReport('IEEE STAGE 1 - READ-ONLY REPOSITORY AUDIT');
addReport('Generated: %s', datestr(now, 31));
addReport('Repository: %s', rootDir);
addReport('MATLAB: %s', version);
addReport('');

%% A. Required repository assets
requiredFiles = {
    'models/WSCC01.slx'
    'models/finalmodel1.slx'
    'models/finalmodel2.slx'
    'models/finalmodel3.slx'
    'results/reviewer_fixed_all_scenarios.csv'
    'results/decoupled_H_D_sensitivity.csv'
    'scripts/fix_all_reviewer_issues.m'
    'paper_orchestra_output/paper.tex'
    'paper_orchestra_output/references.bib'
    'tests/BenchmarkVerificationTest.m'
    };
assetRows = cell(numel(requiredFiles), 4);
addReport('A. REQUIRED FILES');
for k = 1:numel(requiredFiles)
    p = fullfile(rootDir, requiredFiles{k});
    existsFlag = isfile(p);
    bytes = NaN;
    if existsFlag
        d = dir(p);
        bytes = d.bytes;
    end
    assetRows(k,:) = {requiredFiles{k}, existsFlag, bytes, ternaryText(existsFlag, 'FOUND', 'MISSING')};
    addReport('%-58s | %-7s | %s bytes', requiredFiles{k}, ternaryText(existsFlag,'FOUND','MISSING'), fmtNum(bytes));
end
assetTable = cell2table(assetRows, 'VariableNames', {'Path','Exists','Bytes','Status'});
writetable(assetTable, fullfile(outDir, 'required_assets.csv'));
addReport('');

%% B. Inspect scenario and sensitivity CSVs
scenarioFile = fullfile(rootDir, 'results', 'reviewer_fixed_all_scenarios.csv');
sweepFile = fullfile(rootDir, 'results', 'decoupled_H_D_sensitivity.csv');
flags = {};

addReport('B. SCENARIO DATASET');
if isfile(scenarioFile)
    T = readtable(scenarioFile, 'TextType', 'string');
    addReport('Rows: %d | Columns: %d', height(T), width(T));
    requiredCols = ["Scenario","Model","Status","RoCoF_500ms_Hz_s", ...
        "Delta_f_max_Hz","ts_f_s","ts_P_s","Damping_zeta","THDv_pct","THDi_pct"];
    missingCols = requiredCols(~ismember(requiredCols, string(T.Properties.VariableNames)));
    if isempty(missingCols)
        addReport('Required KPI columns: PASS');
    else
        addReport('Required KPI columns: FAIL; missing: %s', strjoin(missingCols, ', '));
        flags(end+1,:) = {'SCENARIO_SCHEMA','FAIL',strjoin(missingCols, ', ')}; %#ok<SAGROW>
    end

    if all(ismember(["Scenario","Model"], string(T.Properties.VariableNames)))
        key = T.Scenario + "|" + T.Model;
        nUnique = numel(unique(key));
        addReport('Scenario/model rows: %d | unique combinations: %d', height(T), nUnique);
        if height(T) ~= nUnique
            flags(end+1,:) = {'DUPLICATE_SCENARIO_MODEL','FAIL',sprintf('%d duplicated rows',height(T)-nUnique)}; %#ok<SAGROW>
        end
        addReport('Rows per scenario:');
        scens = unique(T.Scenario, 'stable');
        for k = 1:numel(scens)
            addReport('  %-28s %d', scens(k), sum(T.Scenario == scens(k)));
        end
    end

    % Detect the known copied S1 baseline in S4.
    requiredBaselineCols = ["f_pre_Hz","RoCoF_500ms_Hz_s","f_extremum_Hz", ...
        "Delta_f_max_Hz","ts_f_s","ts_P_s","dP_peak_MW","dP_surge_pu_pct"];
    if all(ismember(requiredBaselineCols, string(T.Properties.VariableNames)))
        r1 = T(T.Scenario == "S1_LoadStep_30MW" & T.Model == "Model 0 (All-SG)", :);
        r4 = T(T.Scenario == "S4_HighRES_100MVA" & T.Model == "Model 0 (All-SG)", :);
        if height(r1) == 1 && height(r4) == 1
            sameBaseline = isequaln(r1{1,cellstr(requiredBaselineCols)}, r4{1,cellstr(requiredBaselineCols)});
            addReport('S1 vs S4 Model-0 numerical identity: %s', ternaryText(sameBaseline,'YES','NO'));
            if sameBaseline
                flags(end+1,:) = {'S4_BASELINE_COPIED','REVIEW','S4 Model-0 row exactly matches S1 for selected KPIs; inspect scenario assembly.'}; %#ok<SAGROW>
            end
        else
            addReport('S1/S4 Model-0 rows: not uniquely available for comparison.');
        end
    end

    % Flag settling values at the 25 s observation limit.
    for col = ["ts_f_s","ts_P_s"]
        if ismember(col, string(T.Properties.VariableNames))
            v = T.(col);
            if isnumeric(v)
                nCap = sum(abs(v - 25) < 1e-8, 'omitnan');
                addReport('%s values equal to 25 s: %d', col, nCap);
                if nCap > 0
                    flags(end+1,:) = {char("SETTLING_AT_25S_" + col),'REVIEW',sprintf('%d values equal to the 25 s observation horizon; may be right-censored.',nCap)}; %#ok<SAGROW>
                end
            end
        end
    end

    % Flag zeta values at exactly one; do not assume invalid, but require provenance.
    if ismember("Damping_zeta", string(T.Properties.VariableNames))
        z = T.Damping_zeta;
        nOne = sum(abs(z - 1) < 1e-8, 'omitnan');
        addReport('Damping_zeta values exactly 1.0: %d', nOne);
        if nOne > 0
            flags(end+1,:) = {'ZETA_EQUALS_ONE','REVIEW',sprintf('%d values exactly 1.0; verify estimator, fit quality, and whether these are defaults or genuine estimates.',nOne)}; %#ok<SAGROW>
        end
    end

    if ismember("Status", string(T.Properties.VariableNames))
        addReport('Stable rows: %d | Unstable rows: %d', sum(T.Status == "Stable"), sum(T.Status == "Unstable"));
    end
else
    addReport('ERROR: scenario CSV not found.');
    flags(end+1,:) = {'SCENARIO_CSV','FAIL','Missing results/reviewer_fixed_all_scenarios.csv'}; %#ok<SAGROW>
end
addReport('');

addReport('C. SENSITIVITY DATASET');
if isfile(sweepFile)
    S = readtable(sweepFile, 'TextType', 'string');
    addReport('Rows: %d | Columns: %d', height(S), width(S));
    if ismember("RoCoF_500ms_Hz_s", string(S.Properties.VariableNames))
        rr = S.RoCoF_500ms_Hz_s;
        addReport('RoCoF range: %.6g to %.6g Hz/s', min(rr,[],'omitnan'), max(rr,[],'omitnan'));
        nExtreme = sum(abs(rr) > 1.0, 'omitnan');
        addReport('Points with |RoCoF| > 1 Hz/s: %d', nExtreme);
        if nExtreme > 0
            flags(end+1,:) = {'SENSITIVITY_ROCOF_OUTLIERS','REVIEW',sprintf('%d sweep points exceed 1 Hz/s; check operating point, stability and measurement channel.',nExtreme)}; %#ok<SAGROW>
        end
    end
    if ismember("Delta_f_max_Hz", string(S.Properties.VariableNames))
        df = S.Delta_f_max_Hz;
        addReport('Maximum frequency deviation in sweep: %.6g Hz', max(df,[],'omitnan'));
    end
    if all(ismember(["Model","CapacityCase","SweepType","H_s","D_pu"], string(S.Properties.VariableNames)))
        hit = S.Model == "Model 2 (VSG)" & S.CapacityCase == "100MVA" & ...
              S.SweepType == "H_only" & abs(S.H_s - 12) < 1e-8 & abs(S.D_pu - 80) < 1e-8;
        if any(hit)
            addReport('100 MVA VSG H=12 s, D=80 pu point: found (%d row(s)).',sum(hit));
            row = S(find(hit,1),:);
            if ismember("RoCoF_500ms_Hz_s", string(S.Properties.VariableNames))
                addReport('  RoCoF=%.6g Hz/s | Delta-f=%.6g Hz', row.RoCoF_500ms_Hz_s, row.Delta_f_max_Hz);
            end
        else
            addReport('100 MVA VSG H=12 s, D=80 pu point: NOT FOUND.');
        end
    end
else
    addReport('ERROR: sensitivity CSV not found.');
    flags(end+1,:) = {'SWEEP_CSV','FAIL','Missing results/decoupled_H_D_sensitivity.csv'}; %#ok<SAGROW>
end
addReport('');

%% D. Parameter arithmetic check
addReport('D. SYNCHRONVERTER PARAMETER ARITHMETIC');
Sbase = 11e6;
f0 = 60;
H = 5;
Dpu = 80;
wn = 2*pi*f0;
Jexpected = 2*H*Sbase/(wn^2);
DpExpected = Dpu*Sbase/(wn^2);
Jreadme = 154.81;
addReport('Assumed common basis: Sbase=11 MVA, f0=60 Hz, H=5 s, Dpu=80 pu');
addReport('J from J=2*H*Sbase/wn^2: %.6f kg*m^2', Jexpected);
addReport('Dp from Dp=Dpu*Sbase/wn^2: %.6f N*m*s', DpExpected);
addReport('README reported J: %.6f kg*m^2', Jreadme);
addReport('J ratio (reported/calculated): %.6f', Jreadme/Jexpected);
if abs(Jreadme - Jexpected) / Jexpected > 0.01
    flags(end+1,:) = {'SYNCHRONVERTER_J_MISMATCH','FAIL',sprintf('README J=%.4f but common-basis calculation gives %.4f.',Jreadme,Jexpected)}; %#ok<SAGROW>
end
addReport('');

%% E. Static source-code risk scan (does not execute scripts)
addReport('E. STATIC MATLAB SOURCE SCAN');
sourceFiles = [dir(fullfile(rootDir,'*.m')); dir(fullfile(rootDir,'scripts','*.m'))];
sourceRows = {};
patterns = {
    'ABSOLUTE_WINDOWS_PATH', '(?i)[A-Z]:\\[^\r\n''"]+'
    'BDCLOSE_ALL',           '(?i)bdclose\s*\(\s*''all''\s*\)'
    'RESTOREDEFAULTPATH',    '(?i)restoredefaultpath\s*;'
    'CLEAR_COMMAND',         '(?i)(^|[;\s])clear\s*;'
    'ROCOF_GAIN_TEXT',       '(?i)k[_]?rocof'
    };
for k = 1:numel(sourceFiles)
    p = fullfile(sourceFiles(k).folder, sourceFiles(k).name);
    txt = fileread(p);
    rel = strrep(p, [rootDir filesep], '');
    foundLabels = strings(0,1);
    for q = 1:size(patterns,1)
        if ~isempty(regexp(txt, patterns{q,2}, 'once'))
            foundLabels(end+1) = string(patterns{q,1}); %#ok<SAGROW>
        end
    end
    sourceRows(end+1,:) = {rel, strjoin(foundLabels, ';'), numel(txt)}; %#ok<SAGROW>
    if contains(strjoin(foundLabels,';'),'ABSOLUTE_WINDOWS_PATH')
        flags(end+1,:) = {'ABSOLUTE_PATH', 'REVIEW', char(rel + " contains an absolute Windows path; replace with rootDir-relative paths.")}; %#ok<SAGROW>
    end
end
if ~isempty(sourceRows)
    sourceTable = cell2table(sourceRows, 'VariableNames', {'File','StaticFlags','Characters'});
    writetable(sourceTable, fullfile(outDir,'source_scan.csv'));
end

mainDriver = fullfile(rootDir,'scripts','fix_all_reviewer_issues.m');
if isfile(mainDriver)
    txt = fileread(mainDriver);
    if contains(txt,"cands = {'f_out', 'f_vsg_log', 'f_pll'") || contains(txt,"'f_out', 'f_vsg_log'")
        addReport('FREQUENCY CHANNEL ORDER: candidate list places f_out before explicit PCC candidates; verify the physical source of f_out before using the KPI results.');
        flags(end+1,:) = {'FREQUENCY_SOURCE_PRIORITY','FAIL','Main driver prioritizes f_out ahead of w_pcc/f_pcc candidates; inspect exact source and units.'}; %#ok<SAGROW>
    end
end

% Check manuscript source and references file.
bibFile = fullfile(rootDir,'paper_orchestra_output','references.bib');
if isfile(bibFile)
    d = dir(bibFile);
    addReport('references.bib size: %d bytes', d.bytes);
    if d.bytes == 0
        flags(end+1,:) = {'EMPTY_BIB_FILE','FAIL','paper_orchestra_output/references.bib is empty.'}; %#ok<SAGROW>
    end
end

demoFile = fullfile(rootDir,'demo_all.m');
readmeFile = fullfile(rootDir,'README.md');
if isfile(demoFile) && isfile(readmeFile)
    demoText = fileread(demoFile);
    readmeText = fileread(readmeFile);
    if contains(readmeText, "demo_all(''resim'')") || contains(readmeText, "demo_all('resim')")
        if isempty(regexp(demoText, '(?i)function\s+demo_all\s*\([^)]*\)', 'once'))
            flags(end+1,:) = {'DEMO_ENTRYPOINT_MISMATCH','REVIEW','README documents demo_all(''resim''), but demo_all.m may not accept an input argument.'}; %#ok<SAGROW>
        end
    end
end
addReport('');

%% F. Summary and output
addReport('F. FLAGS FOR ENGINEERING REVIEW');
if isempty(flags)
    addReport('No static flags generated. This does NOT establish model validity.');
    flagTable = table(strings(0,1),strings(0,1),strings(0,1), 'VariableNames', {'Check','Severity','Details'});
else
    flagTable = cell2table(flags, 'VariableNames', {'Check','Severity','Details'});
    for k = 1:height(flagTable)
        addReport('[%s] %s | %s', flagTable.Severity{k}, flagTable.Check{k}, flagTable.Details{k});
    end
end
writetable(flagTable, fullfile(outDir,'stage1_flags.csv'));

addReport('');
addReport('IMPORTANT LIMITATIONS');
addReport('- This is a static repository/data audit, not a Simulink simulation.');
addReport('- It does not prove that a signal is PCC frequency; check the physical measurement point.');
addReport('- It does not prove transient stability, controller correctness, SCR, or IEEE 519 compliance.');
addReport('- Do not submit the current KPI table until the flagged issues are resolved and raw simulations are regenerated.');

fid = fopen(reportFile,'w');
if fid < 0
    error('Could not create audit report: %s', reportFile);
end
cleanupObj = onCleanup(@() fclose(fid));
for k = 1:numel(report)
    fprintf(fid,'%s\n',report{k});
end
clear cleanupObj;

fprintf('\nSTAGE 1 READ-ONLY AUDIT COMPLETE\n');
fprintf('Text report : %s\n', reportFile);
fprintf('Flag CSV    : %s\n', fullfile(outDir,'stage1_flags.csv'));
fprintf('Source scan : %s\n', fullfile(outDir,'source_scan.csv'));
fprintf('\nThis script did not modify or simulate any Simulink model.\n');

%% Local utility functions
function addReport(varargin)
    % Shared report buffer in script base workspace through assignin/evalin.
    line = sprintf(varargin{:});
    r = evalin('base','report');
    r{end+1} = line;
    assignin('base','report',r);
end

function s = ternaryText(condition, a, b)
    if condition, s = a; else, s = b; end
end

function s = fmtNum(x)
    if isnan(x), s = 'N/A'; else, s = sprintf('%.0f',x); end
end
