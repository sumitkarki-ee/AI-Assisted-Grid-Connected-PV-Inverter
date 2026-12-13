clc;
% IEEE STAGE 1B - READ-ONLY SLX PACKAGE INSPECTOR
% Purpose:
%   Statically inspect the XML contents of the four WSCC/IEEE 9-bus SLX
%   packages without loading, simulating, saving, or modifying Simulink models.
%
% Outputs (under audit/stage1):
%   stage1B_slx_block_inventory.csv
%   stage1B_slx_signal_candidates.csv
%   stage1B_slx_line_inventory.csv
%   stage1B_slx_static_inspection.txt
%
% Important:
%   - Does NOT call load_system, open_system, sim, save_system, bdclose,
%     restoredefaultpath, or clear.
%   - XML/package inspection is static. It does not establish the physical
%     meaning of a signal without tracing the logged signal through its wires.
%   - Requires MATLAB's XML DOM support (xmlread) and unzip.

scriptDir = fileparts(mfilename('fullpath'));
rootDir = scriptDir;
if ~isfolder(fullfile(rootDir, 'models')) && isfolder(fullfile(pwd, 'models'))
    rootDir = pwd;
end
if ~isfolder(fullfile(rootDir, 'models'))
    error(['Could not find the models folder. Save this script in the repository ' ...
           'root or change MATLAB Current Folder to the repository root.']);
end

outDir = fullfile(rootDir, 'audit', 'stage1');
if ~isfolder(outDir)
    mkdir(outDir);
end

modelFiles = { ...
    fullfile(rootDir, 'models', 'WSCC01.slx'), ...
    fullfile(rootDir, 'models', 'finalmodel1.slx'), ...
    fullfile(rootDir, 'models', 'finalmodel2.slx'), ...
    fullfile(rootDir, 'models', 'finalmodel3.slx')};

% Candidate names/parameters are deliberately broad. Review the resulting
% rows and connection paths; a name match alone is not proof of signal meaning.
keywordExpr = ['(?i)(f_out|w_pcc|f_pcc|freq|frequency|(^|[^a-z])wm([^a-z]|$)|' ...
    'speed|theta|angle|pll|to workspace|outport|goto|from|logsout|' ...
    'signal logging|measurement|voltage sensor|three.phase voltage)'];

blockRows = {};
candidateRows = {};
lineRows = {};
report = {};
report{end+1} = 'IEEE STAGE 1B - READ-ONLY SLX STATIC INSPECTION';
report{end+1} = ['Generated: ' datestr(now, 'yyyy-mm-dd HH:MM:SS')];
report{end+1} = ['Repository: ' rootDir];
report{end+1} = 'Method: unzip SLX packages and inspect XML; no Simulink model is loaded.';
report{end+1} = ' ';

for m = 1:numel(modelFiles)
    slxFile = modelFiles{m};
    [~, modelName] = fileparts(slxFile);
    report{end+1} = ['MODEL: ' modelName];

    if ~isfile(slxFile)
        report{end+1} = ['  MISSING: ' slxFile];
        continue;
    end

    tempDir = [tempname '_slx_audit'];
    mkdir(tempDir);
    cleanupObj = onCleanup(@() localRemoveDir(tempDir)); %#ok<NASGU>

    try
        unzip(slxFile, tempDir);
    catch ME
        report{end+1} = ['  UNZIP ERROR: ' ME.message];
        clear cleanupObj;
        continue;
    end

    xmlFiles = dir(fullfile(tempDir, '**', '*.xml'));
    report{end+1} = sprintf('  XML files found: %d', numel(xmlFiles));
    if isempty(xmlFiles)
        report{end+1} = '  WARNING: no XML files found in SLX package.';
        clear cleanupObj;
        continue;
    end

    modelBlockCount = 0;
    modelCandidateCount = 0;
    modelLineCount = 0;

    for x = 1:numel(xmlFiles)
        xmlPath = fullfile(xmlFiles(x).folder, xmlFiles(x).name);
        relXml = strrep(xmlPath, [tempDir filesep], '');
        try
            doc = xmlread(xmlPath);
        catch ME
            report{end+1} = ['  XML PARSE WARNING (' relXml '): ' ME.message];
            continue;
        end

        blocks = doc.getElementsByTagName('Block');
        for b = 0:blocks.getLength-1
            node = blocks.item(b);
            blockType = localAttr(node, 'BlockType');
            blockName = localAttr(node, 'Name');
            sid = localAttr(node, 'SID');
            maskType = localAttr(node, 'MaskType');
            referenceBlock = localAttr(node, 'ReferenceBlock');
            linkStatus = localAttr(node, 'LinkStatus');
            props = localReadProperties(node);
            propText = strjoin(props, ' | ');
            row = {modelName, relXml, blockType, blockName, sid, maskType, ...
                   referenceBlock, linkStatus, propText};
            blockRows(end+1, :) = row; %#ok<SAGROW>
            modelBlockCount = modelBlockCount + 1;

            searchText = [blockType ' ' blockName ' ' maskType ' ' ...
                          referenceBlock ' ' propText];
            if ~isempty(regexp(searchText, keywordExpr, 'once'))
                candidateRows(end+1, :) = row; %#ok<SAGROW>
                modelCandidateCount = modelCandidateCount + 1;
            end
        end

        lines = doc.getElementsByTagName('Line');
        for q = 0:lines.getLength-1
            node = lines.item(q);
            src = localProperty(node, 'Src');
            dst = localProperty(node, 'Dst');
            sigName = localProperty(node, 'Name');
            if ~isempty(src) || ~isempty(dst) || ~isempty(sigName)
                lineRows(end+1, :) = {modelName, relXml, src, dst, sigName}; %#ok<SAGROW>
                modelLineCount = modelLineCount + 1;
            end
        end
    end

    report{end+1} = sprintf('  Blocks inventoried: %d', modelBlockCount);
    report{end+1} = sprintf('  Signal/name candidates: %d', modelCandidateCount);
    report{end+1} = sprintf('  Line records inventoried: %d', modelLineCount);
    report{end+1} = ' ';
    clear cleanupObj;
end

blockHeaders = {'Model','XmlFile','BlockType','BlockName','SID','MaskType', ...
    'ReferenceBlock','LinkStatus','Parameters'};
lineHeaders = {'Model','XmlFile','Source','Destination','SignalName'};

if isempty(blockRows)
    blockTable = cell2table(cell(0, numel(blockHeaders)), 'VariableNames', blockHeaders);
else
    blockTable = cell2table(blockRows, 'VariableNames', blockHeaders);
end
if isempty(candidateRows)
    candidateTable = cell2table(cell(0, numel(blockHeaders)), 'VariableNames', blockHeaders);
else
    candidateTable = cell2table(candidateRows, 'VariableNames', blockHeaders);
end
if isempty(lineRows)
    lineTable = cell2table(cell(0, numel(lineHeaders)), 'VariableNames', lineHeaders);
else
    lineTable = cell2table(lineRows, 'VariableNames', lineHeaders);
end

writetable(blockTable, fullfile(outDir, 'stage1B_slx_block_inventory.csv'));
writetable(candidateTable, fullfile(outDir, 'stage1B_slx_signal_candidates.csv'));
writetable(lineTable, fullfile(outDir, 'stage1B_slx_line_inventory.csv'));

report{end+1} = 'INTERPRETATION NOTES';
report{end+1} = ['1. Search stage1B_slx_signal_candidates.csv for f_out, w_pcc, f_pcc, ' ...
                  'wm, PLL, voltage measurement and To Workspace blocks.'];
report{end+1} = ['2. Use the Source/Destination SIDs in stage1B_slx_line_inventory.csv ' ...
                  'to trace candidate signals upstream and downstream.'];
report{end+1} = ['3. Subsystem boundaries may require following Inport/Outport SIDs ' ...
                  'between XML system files; do not infer a PCC measurement from a name alone.'];
report{end+1} = ['4. This inspection does not execute model callbacks and cannot prove ' ...
                  'simulation correctness or physical measurement location.'];

reportFile = fullfile(outDir, 'stage1B_slx_static_inspection.txt');
fid = fopen(reportFile, 'w');
if fid < 0
    error('Could not create report file: %s', reportFile);
end
fileCleanup = onCleanup(@() fclose(fid));
for r = 1:numel(report)
    fprintf(fid, '%s\n', report{r});
end

fprintf('\nSTAGE 1B STATIC INSPECTION COMPLETE\n');
fprintf('Blocks: %d | Signal candidates: %d | Line records: %d\n', ...
    height(blockTable), height(candidateTable), height(lineTable));
fprintf('Output folder: %s\n', outDir);
fprintf('No models were loaded, simulated, or modified.\n');

% ------------------------- Local functions -------------------------------
function value = localAttr(node, attrName)
    value = '';
    try
        if node.hasAttribute(attrName)
            value = char(node.getAttribute(attrName));
        end
    catch
        value = '';
    end
end

function props = localReadProperties(node)
    props = {};
    pNodes = node.getElementsByTagName('P');
    for ii = 0:pNodes.getLength-1
        p = pNodes.item(ii);
        pName = localAttr(p, 'Name');
        pValue = '';
        try
            pValue = char(p.getTextContent());
        catch
        end
        if ~isempty(pName) || ~isempty(pValue)
            props{end+1} = [pName '=' pValue]; %#ok<AGROW>
        end
    end
end

function value = localProperty(node, propertyName)
    value = '';
    pNodes = node.getElementsByTagName('P');
    for ii = 0:pNodes.getLength-1
        p = pNodes.item(ii);
        if strcmp(localAttr(p, 'Name'), propertyName)
            try
                value = char(p.getTextContent());
            catch
                value = '';
            end
            return;
        end
    end
end

function localRemoveDir(folder)
    if isfolder(folder)
        try
            rmdir(folder, 's');
        catch
            warning('Could not remove temporary inspection folder: %s', folder);
        end
    end
end
