clc;
% IEEE STAGE 1C - CONNECTION AND MEASUREMENT AUDIT (READ ONLY)
%
% PURPOSE
%   Inspect the actual SLX package XML for:
%     1) G3 synchronous-machine subsystems and their electrical connections;
%     2) Bus 3 V-I measurement block and connected root-level blocks;
%     3) inverter / VSG / synchronverter-related subsystem candidates;
%     4) To Workspace frequency/power logging blocks and nearby signal paths;
%     5) controller-internal frequency signal candidates.
%
% SAFETY
%   This script does NOT load Simulink models, execute model callbacks,
%   simulate, save, edit, disconnect, delete, or rewire any block.
%   It reads SLX ZIP/XML contents only and writes audit CSV/TXT files.
%
% RUN
%   Save this script in the repository root, then run:
%       run('IEEE_STAGE1C_CONNECTION_AUDIT.m')
%
% OUTPUT
%   audit/stage1/stage1C_model_summary.csv
%   audit/stage1/stage1C_g3_bus3_connection.csv
%   audit/stage1/stage1C_root_bus3_neighbours.csv
%   audit/stage1/stage1C_frequency_power_logs.csv
%   audit/stage1/stage1C_converter_candidates.csv
%   audit/stage1/stage1C_connection_audit.txt
%
% NOTE
%   XML connectivity is strong structural evidence, but the final semantic
%   decision about replacement requires checking the complete three-phase
%   electrical path and confirming the intended GFM/GFL terminal location.

scriptDir = fileparts(mfilename('fullpath'));
rootDir = scriptDir;
if ~isfolder(fullfile(rootDir, 'models')) && isfolder(fullfile(pwd, 'models'))
    rootDir = pwd;
end
if ~isfolder(fullfile(rootDir, 'models'))
    error(['Repository root not found. Save this script beside the models folder ' ...
           'or set MATLAB Current Folder to the repository root.']);
end

outDir = fullfile(rootDir, 'audit', 'stage1');
if ~isfolder(outDir), mkdir(outDir); end

modelNames = {'WSCC01','finalmodel1','finalmodel2','finalmodel3'};
modelFiles = cellfun(@(n) fullfile(rootDir,'models',[n '.slx']), ...
    modelNames, 'UniformOutput', false);

summaryRows = {};
g3Rows = {};
neighbourRows = {};
logRows = {};
converterRows = {};
report = {};
report{end+1} = 'IEEE STAGE 1C - READ-ONLY CONNECTION AND MEASUREMENT AUDIT';
report{end+1} = ['Generated: ' datestr(now,'yyyy-mm-dd HH:MM:SS')];
report{end+1} = ['Repository: ' rootDir];
report{end+1} = 'No model was loaded, simulated, modified, or saved.';
report{end+1} = ' ';

for im = 1:numel(modelNames)
    modelName = modelNames{im};
    slxFile = modelFiles{im};
    report{end+1} = ['MODEL: ' modelName];
    if ~isfile(slxFile)
        report{end+1} = ['  MISSING MODEL FILE: ' slxFile];
        summaryRows(end+1,:) = {modelName,false,0,0,0,0,'MODEL FILE MISSING'}; %#ok<SAGROW>
        continue;
    end

    tempDir = [tempname '_stage1c'];
    mkdir(tempDir);
    cleanupObj = onCleanup(@() localRemoveDir(tempDir)); %#ok<NASGU>
    try
        unzip(slxFile,tempDir);
    catch ME
        report{end+1} = ['  UNZIP ERROR: ' ME.message];
        summaryRows(end+1,:) = {modelName,true,0,0,0,0,['UNZIP ERROR: ' ME.message]}; %#ok<SAGROW>
        clear cleanupObj;
        continue;
    end

    xmlFiles = dir(fullfile(tempDir,'**','*.xml'));
    systems = struct('file',{},'rel',{},'doc',{},'blocks',{},'lines',{});
    allBlocks = {};
    allLines = {};
    for ix = 1:numel(xmlFiles)
        xmlPath = fullfile(xmlFiles(ix).folder,xmlFiles(ix).name);
        relXml = strrep(xmlPath,[tempDir filesep],'');
        relXml = strrep(relXml,char(92),'/');
        try
            doc = xmlread(xmlPath);
        catch
            continue;
        end
        [~,sysBase] = fileparts(xmlFiles(ix).name);
        blocks = localReadBlocks(doc,modelName,relXml);
        lines = localReadLines(doc,modelName,relXml);
        systems(end+1) = struct('file',xmlPath,'rel',relXml,'doc',doc, ...
            'blocks',{blocks},'lines',{lines}); %#ok<SAGROW>
        if ~isempty(blocks), allBlocks = [allBlocks; blocks]; end %#ok<AGROW>
        if ~isempty(lines), allLines = [allLines; lines]; end %#ok<AGROW>
    end

    % Locate G3 synchronous-machine block and infer its containing system SID.
    g3Machine = {};
    for ib = 1:size(allBlocks,1)
        bt = allBlocks{ib,3}; bn = allBlocks{ib,4}; props = allBlocks{ib,9};
        isG3Name = ~isempty(regexpi(bn,'(^|[^A-Z0-9])G3([^A-Z0-9]|$)','once'));
        isSyncMachine = ~isempty(regexpi([bt ' ' props], ...
            'Synchronous Machine|spsSynchronousMachine|SourceType=Synchronous Machine','once'));
        if isG3Name && isSyncMachine
            g3Machine(end+1,:) = allBlocks(ib,:); %#ok<SAGROW>
        end
    end

    % From internal system filename system_<SID>.xml, infer parent SubSystem SID.
    g3ParentSids = {};
    for ig = 1:size(g3Machine,1)
        tok = regexp(g3Machine{ig,2},'system_(\d+)\.xml','tokens','once');
        if ~isempty(tok), g3ParentSids{end+1} = tok{1}; end %#ok<SAGROW>
    end
    g3ParentSids = unique(g3ParentSids);

    % Identify root Bus 3 sensor SID from root-system block properties.
    bus3Sids = {};
    rootBlocks = allBlocks(strcmp(allBlocks(:,2),'simulink/systems/system_root.xml'),:);
    for ib = 1:size(rootBlocks,1)
        bn = rootBlocks{ib,4}; props = rootBlocks{ib,9}; sid = rootBlocks{ib,5};
        if ~isempty(regexpi([bn ' ' props],'Bus_3','once')) && ...
                ~isempty(regexpi([bn ' ' props],'V-I Measurement|Three-Phase VI Measurement','once'))
            bus3Sids{end+1} = sid; %#ok<SAGROW>
        end
    end
    bus3Sids = unique(bus3Sids);

    % Check root electrical connector lines from G3 parent subsystem to Bus 3 sensor.
    g3Bus3Evidence = {};
    rootLines = allLines(strcmp(allLines(:,2),'simulink/systems/system_root.xml'),:);
    for il = 1:size(rootLines,1)
        src = rootLines{il,3}; dst = rootLines{il,4}; sig = rootLines{il,5};
        srcSid = localEndpointSid(src); dstSid = localEndpointSid(dst);
        for ip = 1:numel(g3ParentSids)
            for ib = 1:numel(bus3Sids)
                if (strcmp(srcSid,g3ParentSids{ip}) && strcmp(dstSid,bus3Sids{ib})) || ...
                   (strcmp(dstSid,g3ParentSids{ip}) && strcmp(srcSid,bus3Sids{ib}))
                    g3Bus3Evidence(end+1,:) = {modelName,g3ParentSids{ip},bus3Sids{ib},src,dst,sig}; %#ok<SAGROW>
                    g3Rows(end+1,:) = {modelName,g3ParentSids{ip},bus3Sids{ib},src,dst,sig}; %#ok<SAGROW>
                end
            end
        end
    end

    % Collect direct root-level neighbours of the Bus 3 V-I measurement.
    for il = 1:size(rootLines,1)
        src = rootLines{il,3}; dst = rootLines{il,4}; sig = rootLines{il,5};
        srcSid = localEndpointSid(src); dstSid = localEndpointSid(dst);
        for ib = 1:numel(bus3Sids)
            if strcmp(srcSid,bus3Sids{ib}) || strcmp(dstSid,bus3Sids{ib})
                neighbourRows(end+1,:) = {modelName,bus3Sids{ib},src,dst,sig}; %#ok<SAGROW>
            end
        end
    end

    % Identify frequency/power To Workspace blocks and inverter-related candidates.
    nLog = 0; nConv = 0;
    for ib = 1:size(allBlocks,1)
        bt = allBlocks{ib,3}; bn = allBlocks{ib,4}; sid = allBlocks{ib,5};
        rel = allBlocks{ib,2}; props = allBlocks{ib,9};
        if strcmpi(bt,'ToWorkspace') || strcmpi(bt,'To Workspace') || ...
                ~isempty(regexpi(props,'VariableName\s*=\s*(f_out|P_out|.*freq.*|.*power.*)','once'))
            if ~isempty(regexpi([bn ' ' props], ...
                    'f_out|P_out|freq|frequency|power','once'))
                upstream = localFindIncomingLines(allLines,rel,sid);
                logRows(end+1,:) = {modelName,rel,bt,bn,sid,props,upstream}; %#ok<SAGROW>
                nLog = nLog + 1;
            end
        end
        if ~isempty(regexpi([bn ' ' bt ' ' props], ...
                'inverter|synchronverter|VSG|grid.form|voltage.source.converter|VSM','once'))
            converterRows(end+1,:) = {modelName,rel,bt,bn,sid,props}; %#ok<SAGROW>
            nConv = nConv + 1;
        end
    end

    status = 'NO DIRECT ROOT CONNECTOR MATCH FOUND - REVIEW XML PORT BOUNDARIES';
    if ~isempty(g3Machine) && ~isempty(g3Bus3Evidence)
        status = 'G3 MACHINE SUBSYSTEM CONNECTOR IS DIRECTLY WIRED TO BUS 3 V-I MEASUREMENT';
    elseif isempty(g3Machine)
        status = 'G3 SYNCHRONOUS-MACHINE BLOCK NOT FOUND BY NAME/TYPE SCAN';
    elseif isempty(bus3Sids)
        status = 'BUS 3 V-I MEASUREMENT BLOCK NOT IDENTIFIED IN ROOT SYSTEM';
    end

    summaryRows(end+1,:) = {modelName,true,size(allBlocks,1),size(allLines,1), ...
        size(g3Machine,1),nLog,status}; %#ok<SAGROW>
    report{end+1} = sprintf('  Blocks: %d | line records: %d',size(allBlocks,1),size(allLines,1));
    report{end+1} = sprintf('  G3 machine blocks found: %d',size(g3Machine,1));
    report{end+1} = sprintf('  G3 parent subsystem SIDs: %s',strjoin(g3ParentSids,', '));
    report{end+1} = sprintf('  Bus 3 measurement SIDs: %s',strjoin(bus3Sids,', '));
    report{end+1} = ['  G3/BUS3 STATUS: ' status];
    if ~isempty(g3Bus3Evidence)
        for ie = 1:size(g3Bus3Evidence,1)
            report{end+1} = sprintf('    ROOT LINK: %s -> %s (signal label: %s)', ...
                g3Bus3Evidence{ie,4},g3Bus3Evidence{ie,5},g3Bus3Evidence{ie,6});
        end
    end
    report{end+1} = sprintf('  Frequency/power logging candidates: %d',nLog);
    report{end+1} = sprintf('  Converter/controller candidates: %d',nConv);
    report{end+1} = ' ';
    clear cleanupObj;
end

% Write tables.
localWriteTable(summaryRows,{'Model','ModelFileExists','BlockCount','LineRecordCount', ...
    'G3MachineBlockCount','FrequencyPowerLogCandidateCount','G3_Bus3_Assessment'}, ...
    fullfile(outDir,'stage1C_model_summary.csv'));
localWriteTable(g3Rows,{'Model','G3ParentSubsystemSID','Bus3MeasurementSID', ...
    'SourceEndpoint','DestinationEndpoint','SignalName'}, ...
    fullfile(outDir,'stage1C_g3_bus3_connection.csv'));
localWriteTable(neighbourRows,{'Model','Bus3MeasurementSID','SourceEndpoint', ...
    'DestinationEndpoint','SignalName'}, ...
    fullfile(outDir,'stage1C_root_bus3_neighbours.csv'));
localWriteTable(logRows,{'Model','XmlFile','BlockType','BlockName','SID', ...
    'BlockParameters','DirectIncomingConnections'}, ...
    fullfile(outDir,'stage1C_frequency_power_logs.csv'));
localWriteTable(converterRows,{'Model','XmlFile','BlockType','BlockName','SID', ...
    'BlockParameters'},fullfile(outDir,'stage1C_converter_candidates.csv'));

report{end+1} = 'IMPORTANT INTERPRETATION';
report{end+1} = ['A direct G3-subsystem-to-Bus3-measurement connector match is structural ' ...
    'evidence that the G3 branch remains connected at Bus 3.'];
report{end+1} = ['This is not yet an instruction to delete G3. The inverter terminal and ' ...
    'its transformer/filter path must first be identified so the replacement topology ' ...
    'can be rewired without leaving an open network or shorting incompatible voltage levels.'];
report{end+1} = ['This audit does not modify any SLX model. It is safe to run before the ' ...
    'subsequent programmatic repair stage.'];

reportFile = fullfile(outDir,'stage1C_connection_audit.txt');
fid = fopen(reportFile,'w');
if fid < 0, error('Cannot write report: %s',reportFile); end
fc = onCleanup(@() fclose(fid));
for ir = 1:numel(report), fprintf(fid,'%s\n',report{ir}); end

fprintf('\nSTAGE 1C CONNECTION AUDIT COMPLETE\n');
fprintf('Output folder: %s\n',outDir);
fprintf('No Simulink models were loaded or modified.\n');
fprintf('Review stage1C_model_summary.csv and stage1C_g3_bus3_connection.csv first.\n');

% ----------------------------- Local functions --------------------------
function rows = localReadBlocks(doc,modelName,relXml)
    rows = {};
    nodes = doc.getElementsByTagName('Block');
    for k = 0:nodes.getLength-1
        n = nodes.item(k);
        rows(end+1,:) = {modelName,relXml,localAttr(n,'BlockType'), ...
            localAttr(n,'Name'),localAttr(n,'SID'),localAttr(n,'MaskType'), ...
            localAttr(n,'ReferenceBlock'),localAttr(n,'LinkStatus'), ...
            strjoin(localReadProperties(n),' | ')}; %#ok<AGROW>
    end
end

function rows = localReadLines(doc,modelName,relXml)
    rows = {};
    nodes = doc.getElementsByTagName('Line');
    for k = 0:nodes.getLength-1
        n = nodes.item(k);
        src = localDirectProperty(n,'Src');
        dst = localDirectProperty(n,'Dst');
        sig = localDirectProperty(n,'Name');
        if ~isempty(src) || ~isempty(dst) || ~isempty(sig)
            rows(end+1,:) = {modelName,relXml,src,dst,sig}; %#ok<AGROW>
        end
        % Record branch destinations independently; a Line can have several branches.
        branches = n.getElementsByTagName('Branch');
        for b = 0:branches.getLength-1
            br = branches.item(b);
            bdst = localDirectProperty(br,'Dst');
            if ~isempty(bdst)
                rows(end+1,:) = {modelName,relXml,src,bdst,sig}; %#ok<AGROW>
            end
        end
    end
end

function props = localReadProperties(node)
    props = {};
    pNodes = node.getElementsByTagName('P');
    for k = 0:pNodes.getLength-1
        p = pNodes.item(k);
        nm = localAttr(p,'Name');
        val = '';
        try, val = char(p.getTextContent()); catch, end
        if ~isempty(nm), props{end+1} = [nm '=' val]; end %#ok<AGROW>
    end
end

function value = localDirectProperty(node,wanted)
    value = '';
    kids = node.getChildNodes();
    for k = 0:kids.getLength-1
        child = kids.item(k);
        if child.getNodeType() == 1 && strcmp(char(child.getNodeName()),'P')
            if strcmp(localAttr(child,'Name'),wanted)
                try, value = char(child.getTextContent()); catch, value = ''; end
                return;
            end
        end
    end
end

function value = localAttr(node,wanted)
    value = '';
    try
        if node.hasAttribute(wanted), value = char(node.getAttribute(wanted)); end
    catch
        value = '';
    end
end

function sid = localEndpointSid(endpoint)
    sid = '';
    if isempty(endpoint), return; end
    tok = regexp(strtrim(endpoint),'^(?:\d+::)?(\d+)(?::\d+)?#','tokens','once');
    if ~isempty(tok), sid = tok{1}; end
end

function incoming = localFindIncomingLines(lines,relXml,dstSid)
    found = {};
    for k = 1:size(lines,1)
        if strcmp(lines{k,2},relXml) && strcmp(localEndpointSid(lines{k,4}),dstSid)
            found{end+1} = [lines{k,3} ' -> ' lines{k,4}]; %#ok<AGROW>
        end
    end
    incoming = strjoin(found,' ; ');
end

function localWriteTable(rows,headers,fileName)
    if isempty(rows)
        T = cell2table(cell(0,numel(headers)),'VariableNames',headers);
    else
        T = cell2table(rows,'VariableNames',headers);
    end
    writetable(T,fileName);
end

function localRemoveDir(folder)
    if isfolder(folder)
        try, rmdir(folder,'s'); catch, warning('Could not remove temp folder: %s',folder); end
    end
end
