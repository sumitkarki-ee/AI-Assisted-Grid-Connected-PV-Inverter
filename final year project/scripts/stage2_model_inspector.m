clc;
%% STAGE 2 MODEL INSPECTOR - Programmatic Simulink API inspection
% Inspects WSCC01, finalmodel1, finalmodel2, finalmodel3.
% Writes results to audit/stage2/.

rootDir = fileparts(mfilename('fullpath'));
if isempty(rootDir) || ~isfolder(fullfile(rootDir,'models'))
    rootDir = pwd;
end
if ~isfolder(fullfile(rootDir,'models'))
    rootDir = 'D:\Projects\final year project';
end
if ~isfolder(fullfile(rootDir,'models'))
    error('Run from repository root.');
end
outDir = fullfile(rootDir,'audit','stage2');
if ~isfolder(outDir), mkdir(outDir); end

modelNames = {'WSCC01','finalmodel1','finalmodel2','finalmodel3'};
modelFiles = cellfun(@(n) fullfile(rootDir,'models',[n '.slx']), modelNames, 'UniformOutput', false);

blockRows = cell(0,7); twRows = cell(0,7); g2g3Rows = cell(0,5); busRows = cell(0,4);
xformerRows = cell(0,4); filterRows = cell(0,5); breakerRows = cell(0,5); measureRows = cell(0,5);
converterRows = cell(0,5); logProvenance = cell(0,5);

fid = fopen(fullfile(outDir,'stage2_model_inspection.txt'),'w');
wf = @(varargin) fprintf(fid, varargin{:});

for mi = 1:numel(modelNames)
    mdl = modelNames{mi};
    slx = modelFiles{mi};
    wf('\n================================================================================\n');
    wf('MODEL: %s\n', mdl);
    wf('File: %s\n', slx);
    wf('================================================================================\n');
    if ~isfile(slx), wf('  MISSING FILE\n'); continue; end
    if bdIsLoaded(mdl), close_system(mdl, 0); end
    try, load_system(slx); catch ME
        wf('  LOAD ERROR: %s\n', ME.message); continue;
    end

    cfg.StopTime = get_param(mdl,'StopTime');
    cfg.SolverType = get_param(mdl,'SolverType');
    cfg.Solver = get_param(mdl,'Solver');
    cfg.SimMode = get_param(mdl,'SimulationMode');
    cfg.FixedStep = get_param(mdl,'FixedStep');
    wf('  Config: StopTime=%s SolverType=%s Solver=%s SimMode=%s FixedStep=%s\n', ...
        cfg.StopTime, cfg.SolverType, cfg.Solver, cfg.SimMode, cfg.FixedStep);

    allBlks = find_system(mdl, 'MatchFilter', @Simulink.match.allVariants);
    wf('  Total blocks: %d\n', numel(allBlks));
    for bi = 1:numel(allBlks)
        p = allBlks{bi};
        if strcmp(p, mdl), continue; end
        bt = ''; try, bt = get_param(p,'BlockType'); catch, continue; end
        bn = ''; try, bn = get_param(p,'Name'); catch, end
        mt = ''; try mt = get_param(p,'MaskType'); catch, end
        rb = ''; try rb = get_param(p,'ReferenceBlock'); catch, end
        ptext = '';
        switch bt
            case 'Three-Phase Transformer (Two Windings)'
                ptext = sprintf('R1=%s R2=%s L1=%s L2=%s M=%s', ...
                    get_param(p,'R1'),get_param(p,'R2'),get_param(p,'L1'),get_param(p,'L2'),get_param(p,'M'));
                try, ptext = [ptext, sprintf(' Conn1=%s Conn2=%s', get_param(p,'Connection1'), get_param(p,'Connection2'))]; catch, end
                try, ptext = [ptext, sprintf(' NomP=%s V1=%s V2=%s f=%s', ...
                    get_param(p,'NominalPower'),get_param(p,'NominalVoltage1'),get_param(p,'NominalVoltage2'),get_param(p,'Frequency'))]; catch, end
                xformerRows(end+1,:) = {mdl, p, bn, ptext};
            case 'Three-Phase Series RLC Branch'
                ptext = sprintf('R=%s L=%s C=%s', get_param(p,'R'), get_param(p,'L'), get_param(p,'C'));
                filterRows(end+1,:) = {mdl, p, bt, bn, ptext};
            case 'Three-Phase Parallel RLC Load'
            case 'Three-Phase Breaker'
                ptext = sprintf('InitialState=%s SwitchTimes=%s', get_param(p,'InitialState'), get_param(p,'SwitchTimes'));
                breakerRows(end+1,:) = {mdl, p, bt, bn, ptext};
            case 'Three-Phase VI Measurement'
            case 'Three-Phase V-I Measurement'
                ptext = sprintf('VoltageMeas=%s CurrentMeas=%s', get_param(p,'VoltageMeasurement'), get_param(p,'CurrentMeasurement'));
                measureRows(end+1,:) = {mdl, p, bt, bn, ptext};
            case 'Universal Bridge'
            case 'Two-Level Converter'
                converterRows(end+1,:) = {mdl, p, bt, bn, ''};
            case 'Synchronous Machine'
            case 'spsSynchronousMachine'
            case 'SubSystem'
                lname = lower(bn);
                if contains(lname,'g2') || contains(lname,'g3') || contains(lname,'g1')
                    g2g3Rows(end+1,:) = {mdl, p, bt, bn, ''};
                end
                if contains(lname,'bus') || contains(lname,'18 kv') || contains(lname,'13.8 kv') || contains(lname,'230 kv') || contains(lname,'16.5 kv')
                    busRows(end+1,:) = {mdl, p, bt, bn};
                end
        end
        if any(strcmp(bt,{'SubSystem','Synchronous Machine','spsSynchronousMachine','Three-Phase Transformer (Two Windings)', ...
            'Universal Bridge','Two-Level Converter','Three-Phase Series RLC Branch','Three-Phase V-I Measurement', ...
            'Three-Phase VI Measurement','Three-Phase Breaker','Three-Phase Parallel RLC Load','ToWorkspace','Gain','Bus Selector','Mux','From','Goto','Constant','Step'}))
            blockRows(end+1,:) = {mdl, p, bt, bn, mt, rb, ptext};
        end
    end

    wf('  G2/G3 candidate blocks:\n');
    if isempty(g2g3Rows), wf('    (none in this model)\n'); end
    for r = 1:size(g2g3Rows,1)
        if strcmp(g2g3Rows{r,1}, mdl)
            wf('    %s | %s | %s\n', g2g3Rows{r,2}, g2g3Rows{r,3}, g2g3Rows{r,4});
        end
    end

    twBlks = find_system(mdl, 'MatchFilter', @Simulink.match.allVariants, 'BlockType', 'ToWorkspace');
    wf('  To Workspace blocks (%d):\n', numel(twBlks));
    for ti = 1:numel(twBlks)
        p = twBlks{ti};
        vn = get_param(p,'VariableName');
        sf = get_param(p,'SaveFormat'); st = get_param(p,'SampleTime');
        pc = get_param(p,'PortConnectivity');
        src = 'NONE'; sport = '';
        if ~isempty(pc) && ~isempty(pc(1).SrcBlock) && pc(1).SrcBlock ~= -1
            src = getfullname(pc(1).SrcBlock); sport = num2str(pc(1).SrcPort+1);
            srcType = get_param(pc(1).SrcBlock,'BlockType');
            srcName = get_param(pc(1).SrcBlock,'Name');
            wf('    %-32s | Var=%-14s | Src=%s [%s] port %s\n', ...
                p, vn, src, srcType, sport);
            logProvenance(end+1,:) = {mdl, vn, src, sport, srcName};
        else
            wf('    %-32s | Var=%-14s | Src=NONE\n', p, vn);
            logProvenance(end+1,:) = {mdl, vn, 'NONE', '', ''};
        end
        twRows(end+1,:) = {mdl, p, vn, sf, st, src, sport};
    end

    close_system(mdl, 0);
end
fclose(fid);

wheaders = {'Model','BlockPath','BlockType','Name','MaskType','ReferenceBlock','Params'};
if isempty(blockRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(blockRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_block_inventory.csv'));
wheaders = {'Model','BlockPath','VariableName','SaveFormat','SampleTime','SrcBlock','SrcPort'};
if isempty(twRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(twRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_toworkspace.csv'));
wheaders = {'Model','Variable','SourceBlock','SourcePort','SourceName'};
if isempty(logProvenance), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(logProvenance,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_logging_provenance.csv'));
wheaders = {'Model','BlockPath','BlockType','Name','Note'};
if isempty(g2g3Rows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(g2g3Rows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_g2g3_blocks.csv'));
wheaders = {'Model','BlockPath','BlockType','Name'};
if isempty(busRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(busRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_bus_blocks.csv'));
wheaders = {'Model','BlockPath','Name','Params'};
if isempty(xformerRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(xformerRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_transformers.csv'));
wheaders = {'Model','BlockPath','BlockType','Name','Params'};
if isempty(filterRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(filterRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_filters.csv'));
if isempty(breakerRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(breakerRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_breakers.csv'));
if isempty(measureRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(measureRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_measurements.csv'));
wheaders = {'Model','BlockPath','BlockType','Name','Params'};
if isempty(converterRows), T = cell2table(cell(0,numel(wheaders)),'VariableNames',wheaders); else, T = cell2table(converterRows,'VariableNames',wheaders); end
writetable(T, fullfile(outDir,'stage2_converters.csv'));

fprintf('STAGE 2 MODEL INSPECTION COMPLETE. Output: %s\n', outDir);