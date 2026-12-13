clc;
% IEEE STAGE 1D - DEEP TOPOLOGY, CONVERTER-PATH AND SIGNAL-PROVENANCE AUDIT
%
% READ-ONLY PURPOSE
%   1) Export every root-level electrical connector edge for the four models.
%   2) Identify the actual blocks connected to Bus 3 measurement SID and G3 SID.
%   3) Identify converter, DC-link, filter, transformer, breaker and sensor blocks,
%      then list their immediate electrical neighbours and port numbers.
%   4) Export the G3-containing subsystem's internal blocks and connection edges.
%   5) Trace the immediate source block/port feeding each To Workspace block,
%      especially P_out and f_out.
%   6) Identify VSG / synchronverter / RoCoF-related controller candidates.
%
% SAFETY
%   This script reads SLX ZIP/XML package contents only. It does NOT call
%   load_system, open_system, sim, set_param, add_line, delete_block, save_system,
%   or modify any SLX model. Only CSV and TXT audit reports are written.
%
% RUN FROM REPOSITORY ROOT:
%   run('IEEE_STAGE1D_DEEP_TOPOLOGY_AUDIT.m')
%
% OUTPUT FOLDER: audit/stage1D
%
% IMPORTANT LIMITATION
%   This is a structural XML audit. It does not prove load-flow solvability,
%   correct voltage matching, converter control stability, or runtime behavior.
%   Inspect all three phases and both sides of every series measurement/filter/
%   transformer before authorizing any topology repair.

scriptDir = fileparts(mfilename('fullpath'));
rootDir = scriptDir;
if ~isfolder(fullfile(rootDir,'models')) && isfolder(fullfile(pwd,'models'))
    rootDir = pwd;
end
if ~isfolder(fullfile(rootDir,'models'))
    error(['Cannot locate the repository models folder. Save this script in the ' ...
           'repository root or set MATLAB Current Folder to the repository root.']);
end

outDir = fullfile(rootDir,'audit','stage1D');
if ~isfolder(outDir), mkdir(outDir); end

modelNames = {'WSCC01','finalmodel1','finalmodel2','finalmodel3'};

% Output row buffers.
blockRows = {};
allEdgeRows = {};
rootElectricalRows = {};
bus3G3Rows = {};
converterAdjRows = {};
logSourceRows = {};
controllerRows = {};
internalG3EdgeRows = {};
report = {};

report{end+1} = 'IEEE STAGE 1D - DEEP TOPOLOGY AND SIGNAL-PROVENANCE AUDIT';
report{end+1} = ['Generated: ' datestr(now,'yyyy-mm-dd HH:MM:SS')];
report{end+1} = ['Repository: ' rootDir];
report{end+1} = 'READ ONLY: no Simulink model was loaded, simulated, changed, or saved.';
report{end+1} = ' ';

for im = 1:numel(modelNames)
    modelName = modelNames{im};
    slxFile = fullfile(rootDir,'models',[modelName '.slx']);
    report{end+1} = ['MODEL: ' modelName];

    if ~isfile(slxFile)
        report{end+1} = ['  MISSING MODEL: ' slxFile];
        report{end+1} = ' ';
        continue;
    end

    tempDir = [tempname '_stage1d'];
    mkdir(tempDir);
    tempCleanup = onCleanup(@() localRemoveDir(tempDir)); %#ok<NASGU>
    try
        unzip(slxFile,tempDir);
    catch ME
        report{end+1} = ['  UNZIP ERROR: ' ME.message];
        report{end+1} = ' ';
        clear tempCleanup;
        continue;
    end

    xmlFiles = dir(fullfile(tempDir,'**','*.xml'));
    modelBlocks = {};
    modelEdges = {};

    for ix = 1:numel(xmlFiles)
        xmlPath = fullfile(xmlFiles(ix).folder,xmlFiles(ix).name);
        relXml = strrep(xmlPath,[tempDir filesep],'');
        relXml = strrep(relXml,char(92),'/');
        try
            doc = xmlread(xmlPath);
        catch
            continue;
        end
        b = localReadBlocks(doc,modelName,relXml);
        e = localReadEdges(doc,modelName,relXml);
        if ~isempty(b), modelBlocks = [modelBlocks; b]; end %#ok<AGROW>
        if ~isempty(e), modelEdges = [modelEdges; e]; end %#ok<AGROW>
    end

    if isempty(modelBlocks)
        report{end+1} = '  No XML Block records were parsed.';
        report{end+1} = ' ';
        clear tempCleanup;
        continue;
    end

    % Add all blocks to global inventory.
    for ib = 1:size(modelBlocks,1)
        blockRows(end+1,:) = modelBlocks(ib,:); %#ok<SAGROW>
    end

    % Export all parsed line records with resolved endpoint descriptions.
    enrichedEdges = localEnrichEdges(modelEdges,modelBlocks);
    for ie = 1:size(enrichedEdges,1)
        allEdgeRows(end+1,:) = enrichedEdges(ie,:); %#ok<SAGROW>
    end

    rootRel = 'simulink/systems/system_root.xml';
    rootBlocks = modelBlocks(strcmp(modelBlocks(:,2),rootRel),:);
    rootEdges = modelEdges(strcmp(modelEdges(:,2),rootRel),:);
    rootEnriched = localEnrichEdges(rootEdges,rootBlocks);

    % Every root-level edge whose two endpoints are electrical conserving ports.
    for ie = 1:size(rootEnriched,1)
        if strcmp(rootEnriched{ie,15},'YES')
            rootElectricalRows(end+1,:) = rootEnriched(ie,:); %#ok<SAGROW>
        end
    end

    % Locate G3 machine and infer its parent subsystem SID from system_<SID>.xml.
    g3MachineRows = {};
    g3ParentSids = {};
    for ib = 1:size(modelBlocks,1)
        btype = modelBlocks{ib,3};
        bname = modelBlocks{ib,4};
        bprops = modelBlocks{ib,8};
        isG3 = ~isempty(regexpi(bname,'(^|[^A-Z0-9])G3([^A-Z0-9]|$)','once'));
        isMachine = ~isempty(regexpi([btype ' ' bprops], ...
            'Synchronous Machine|spsSynchronousMachine','once'));
        if isG3 && isMachine
            g3MachineRows(end+1,:) = modelBlocks(ib,:); %#ok<SAGROW>
            tok = regexp(modelBlocks{ib,2},'system_(\d+)\.xml','tokens','once');
            if ~isempty(tok), g3ParentSids{end+1} = tok{1}; end %#ok<SAGROW>
        end
    end
    g3ParentSids = unique(g3ParentSids);

    % Locate Bus 3 V-I sensor in the root XML.
    bus3Sids = {};
    for ib = 1:size(rootBlocks,1)
        bname = rootBlocks{ib,4};
        bprops = rootBlocks{ib,8};
        if ~isempty(regexpi([bname ' ' bprops],'Bus_3','once')) && ...
           ~isempty(regexpi([rootBlocks{ib,3} ' ' bprops], ...
               'V-I Measurement|Three-Phase VI Measurement','once'))
            bus3Sids{end+1} = rootBlocks{ib,5}; %#ok<SAGROW>
        end
    end
    bus3Sids = unique(bus3Sids);

    % Bus 3 and G3 immediate adjacency, resolved to readable block labels.
    busTargets = unique([bus3Sids(:); g3ParentSids(:)]);
    for it = 1:numel(busTargets)
        targetSid = busTargets{it};
        for ie = 1:size(rootEnriched,1)
            srcSid = rootEnriched{ie,3}; dstSid = rootEnriched{ie,7};
            if strcmp(srcSid,targetSid) || strcmp(dstSid,targetSid)
                kind = 'OTHER';
                if any(strcmp(bus3Sids,targetSid)), kind = 'BUS3_SENSOR'; end
                if any(strcmp(g3ParentSids,targetSid)), kind = 'G3_PARENT_SUBSYSTEM'; end
                bus3G3Rows(end+1,:) = [{modelName,kind,targetSid},rootEnriched(ie,2:end)]; %#ok<SAGROW>
            end
        end
    end

    % Find power-electronic and balance-of-plant candidate blocks, then export
    % their immediate neighbours in the same XML system.
    for ib = 1:size(modelBlocks,1)
        rel = modelBlocks{ib,2}; btype = modelBlocks{ib,3};
        bname = modelBlocks{ib,4}; sid = modelBlocks{ib,5};
        bprops = modelBlocks{ib,8}; bref = modelBlocks{ib,7};
        searchText = [bname ' ' btype ' ' bref ' ' bprops];
        className = '';
        if ~isempty(regexpi(searchText, ...
           'Universal Bridge|IGBT|MOSFET|GTO|Voltage Source Converter|VSC|PWM Converter|Converter','once'))
            className = 'POWER_ELECTRONIC_CONVERTER';
        elseif ~isempty(regexpi(searchText, ...
           'Three-Phase Transformer|Transformer \(Two Windings\)|Transformer','once'))
            className = 'TRANSFORMER';
        elseif ~isempty(regexpi(searchText, ...
           'Series RLC Branch|Three-Phase Breaker|LC Filter|LCL Filter|PI Section Line','once'))
            className = 'FILTER_LINE_OR_BREAKER';
        elseif ~isempty(regexpi(searchText,'V-I Measurement|Three-Phase VI Measurement','once'))
            className = 'ELECTRICAL_MEASUREMENT';
        end
        if ~isempty(className)
            candidateRows = modelEdges(strcmp(modelEdges(:,2),rel),:);
            for ie = 1:size(candidateRows,1)
                [srcSid,srcClass,srcPort] = localEndpointInfo(candidateRows{ie,3});
                [dstSid,dstClass,dstPort] = localEndpointInfo(candidateRows{ie,4});
                if strcmp(srcSid,sid)
                    [nbrName,nbrType] = localBlockLabel(modelBlocks,rel,dstSid);
                    converterAdjRows(end+1,:) = {modelName,className,rel,bname,btype,sid, ...
                        candidateRows{ie,3},srcClass,srcPort,candidateRows{ie,4}, ...
                        dstSid,nbrName,nbrType,candidateRows{ie,5}, ...
                        localYesNo(localIsElectricalPort(srcClass) && localIsElectricalPort(dstClass))}; %#ok<SAGROW>
                elseif strcmp(dstSid,sid)
                    [nbrName,nbrType] = localBlockLabel(modelBlocks,rel,srcSid);
                    converterAdjRows(end+1,:) = {modelName,className,rel,bname,btype,sid, ...
                        candidateRows{ie,4},dstClass,dstPort,candidateRows{ie,3}, ...
                        srcSid,nbrName,nbrType,candidateRows{ie,5}, ...
                        localYesNo(localIsElectricalPort(srcClass) && localIsElectricalPort(dstClass))}; %#ok<SAGROW>
                end
            end
        end
    end

    % Identify controller-related blocks. These are candidates, not proof of
    % an active controller path; tags and port connectivity must be reviewed.
    for ib = 1:size(modelBlocks,1)
        btype = modelBlocks{ib,3}; bname = modelBlocks{ib,4};
        bprops = modelBlocks{ib,8}; bref = modelBlocks{ib,7};
        searchText = [btype ' ' bname ' ' bref ' ' bprops];
        if ~isempty(regexpi(searchText, ...
           'synchronverter|synchronverter|VSG|VSM|RoCoF|Kvp_vsg|Kvi_vsg|VSMfreq|virtual inertia|virtual damping|k_rocof','once'))
            controllerRows(end+1,:) = modelBlocks(ib,:); %#ok<SAGROW>
        end
    end

    % Trace each To Workspace block to its direct source block and source port.
    for ib = 1:size(modelBlocks,1)
        btype = modelBlocks{ib,3}; bname = modelBlocks{ib,4}; sid = modelBlocks{ib,5};
        rel = modelBlocks{ib,2}; bprops = modelBlocks{ib,8};
        isToWorkspace = strcmpi(btype,'ToWorkspace') || ...
            ~isempty(regexpi(bprops,'VariableName\s*=','once'));
        if ~isToWorkspace, continue; end
        varName = localExtractProperty(bprops,'VariableName');
        if isempty(varName), varName = bname; end
        sameSystemEdges = modelEdges(strcmp(modelEdges(:,2),rel),:);
        incomingCount = 0;
        for ie = 1:size(sameSystemEdges,1)
            [srcSid,srcClass,srcPort] = localEndpointInfo(sameSystemEdges{ie,3});
            [dstSid,dstClass,dstPort] = localEndpointInfo(sameSystemEdges{ie,4});
            if strcmp(dstSid,sid)
                [srcName,srcType] = localBlockLabel(modelBlocks,rel,srcSid);
                logSourceRows(end+1,:) = {modelName,rel,varName,bname,sid, ...
                    sameSystemEdges{ie,3},srcSid,srcClass,srcPort,srcName,srcType, ...
                    sameSystemEdges{ie,4},dstClass,dstPort,sameSystemEdges{ie,5}}; %#ok<SAGROW>
                incomingCount = incomingCount + 1;
            end
        end
        if incomingCount == 0
            logSourceRows(end+1,:) = {modelName,rel,varName,bname,sid, ...
                '', '', '', '', 'NO DIRECT SOURCE FOUND', '', '', '', '', ''}; %#ok<SAGROW>
        end
    end

    % Export all edges internal to the system that contains G3.
    for ip = 1:numel(g3ParentSids)
        g3Rel = ['simulink/systems/system_' g3ParentSids{ip} '.xml'];
        g3Edges = modelEdges(strcmp(modelEdges(:,2),g3Rel),:);
        g3Blocks = modelBlocks(strcmp(modelBlocks(:,2),g3Rel),:);
        g3Enriched = localEnrichEdges(g3Edges,g3Blocks);
        for ie = 1:size(g3Enriched,1)
            internalG3EdgeRows(end+1,:) = [{modelName,g3ParentSids{ip}},g3Enriched(ie,2:end)]; %#ok<SAGROW>
        end
    end

    % Model-specific concise report.
    report{end+1} = sprintf('  Parsed blocks: %d | parsed line/branch edges: %d', ...
        size(modelBlocks,1),size(modelEdges,1));
    report{end+1} = sprintf('  Root-level electrical edges: %d', ...
        sum(strcmp(rootEnriched(:,15),'YES')));
    report{end+1} = sprintf('  G3 machine blocks: %d | G3 parent SID(s): %s', ...
        size(g3MachineRows,1),strjoin(g3ParentSids,', '));
    report{end+1} = sprintf('  Bus 3 measurement SID(s): %s',strjoin(bus3Sids,', '));

    for it = 1:numel(busTargets)
        targetSid = busTargets{it};
        if any(strcmp(bus3Sids,targetSid))
            label = 'BUS 3 V-I SENSOR';
        else
            label = 'G3 PARENT SUBSYSTEM';
        end
        report{end+1} = ['  ' label ' SID ' targetSid ' immediate connections:'];
        found = 0;
        for ie = 1:size(rootEnriched,1)
            if strcmp(rootEnriched{ie,3},targetSid) || strcmp(rootEnriched{ie,7},targetSid)
                report{end+1} = sprintf('    %s [%s:%s] <-> %s [%s:%s] | physical=%s', ...
                    rootEnriched{ie,4},rootEnriched{ie,5},rootEnriched{ie,6}, ...
                    rootEnriched{ie,8},rootEnriched{ie,9},rootEnriched{ie,10}, ...
                    rootEnriched{ie,15});
                found = found + 1;
            end
        end
        if found == 0, report{end+1} = '    No direct line edge found.'; end
    end

    report{end+1} = '  Root converter / transformer / filter electrical neighbours:';
    rootCandCount = 0;
    for ir = 1:size(converterAdjRows,1)
        if strcmp(converterAdjRows{ir,1},modelName) && ...
           strcmp(converterAdjRows{ir,3},rootRel) && ...
           strcmp(converterAdjRows{ir,15},'YES')
            report{end+1} = sprintf('    %s SID %s -- %s SID %s | %s <-> %s', ...
                converterAdjRows{ir,5},converterAdjRows{ir,6}, ...
                converterAdjRows{ir,13},converterAdjRows{ir,11}, ...
                converterAdjRows{ir,4},converterAdjRows{ir,12});
            rootCandCount = rootCandCount + 1;
        end
    end
    if rootCandCount == 0
        report{end+1} = '    No resolved root-level electrical neighbour rows for candidates.';
    end

    report{end+1} = '  To Workspace immediate signal sources:';
    logCount = 0;
    for ir = 1:size(logSourceRows,1)
        if strcmp(logSourceRows{ir,1},modelName)
            report{end+1} = sprintf('    %s <- %s (%s), source port %s', ...
                logSourceRows{ir,3},logSourceRows{ir,10},logSourceRows{ir,11}, ...
                [logSourceRows{ir,8} ':' logSourceRows{ir,9}]);
            logCount = logCount + 1;
        end
    end
    if logCount == 0, report{end+1} = '    No To Workspace blocks detected.'; end
    report{end+1} = ' ';

    clear tempCleanup;
end

% Write the audit tables.
localWriteTable(blockRows,{'Model','XmlFile','BlockType','BlockName','SID', ...
    'MaskType','ReferenceBlock','BlockParameters'}, ...
    fullfile(outDir,'stage1D_block_inventory.csv'));
localWriteTable(allEdgeRows,{'Model','XmlFile','SrcSID','SrcBlockName','SrcBlockType', ...
    'SrcPortClass','SrcPortNumber','DstSID','DstBlockName','DstBlockType', ...
    'DstPortClass','DstPortNumber','SignalName','EdgeKind','IsElectricalConnection'}, ...
    fullfile(outDir,'stage1D_all_connection_edges.csv'));
localWriteTable(rootElectricalRows,{'Model','XmlFile','SrcSID','SrcBlockName','SrcBlockType', ...
    'SrcPortClass','SrcPortNumber','DstSID','DstBlockName','DstBlockType', ...
    'DstPortClass','DstPortNumber','SignalName','EdgeKind','IsElectricalConnection'}, ...
    fullfile(outDir,'stage1D_root_electrical_edges.csv'));
localWriteTable(bus3G3Rows,{'Model','TargetClass','TargetSID','XmlFile','SrcSID', ...
    'SrcBlockName','SrcBlockType','SrcPortClass','SrcPortNumber','DstSID', ...
    'DstBlockName','DstBlockType','DstPortClass','DstPortNumber','SignalName', ...
    'EdgeKind','IsElectricalConnection'}, ...
    fullfile(outDir,'stage1D_bus3_g3_adjacency.csv'));
localWriteTable(converterAdjRows,{'Model','CandidateClass','XmlFile','CandidateBlockName', ...
    'CandidateBlockType','CandidateSID','CandidateEndpoint','CandidatePortClass', ...
    'CandidatePortNumber','NeighbourEndpoint','NeighbourSID','NeighbourBlockName', ...
    'NeighbourBlockType','SignalName','IsElectricalConnection'}, ...
    fullfile(outDir,'stage1D_converter_filter_adjacency.csv'));
localWriteTable(logSourceRows,{'Model','XmlFile','WorkspaceVariable','WorkspaceBlockName', ...
    'WorkspaceBlockSID','SourceEndpoint','SourceSID','SourcePortClass','SourcePortNumber', ...
    'SourceBlockName','SourceBlockType','DestinationEndpoint','DestinationPortClass', ...
    'DestinationPortNumber','SignalName'}, ...
    fullfile(outDir,'stage1D_logging_signal_sources.csv'));
localWriteTable(controllerRows,{'Model','XmlFile','BlockType','BlockName','SID', ...
    'MaskType','ReferenceBlock','BlockParameters'}, ...
    fullfile(outDir,'stage1D_controller_candidates.csv'));
localWriteTable(internalG3EdgeRows,{'Model','G3ParentSID','XmlFile','SrcSID', ...
    'SrcBlockName','SrcBlockType','SrcPortClass','SrcPortNumber','DstSID', ...
    'DstBlockName','DstBlockType','DstPortClass','DstPortNumber','SignalName', ...
    'EdgeKind','IsElectricalConnection'}, ...
    fullfile(outDir,'stage1D_internal_g3_edges.csv'));

report{end+1} = 'INTERPRETATION RULES';
report{end+1} = ['1) A root edge from G3 subsystem SID 555 to Bus 3 sensor SID 9 proves ' ...
    'that the G3 branch is still connected through that measurement block.'];
report{end+1} = ['2) A converter component being present is not proof that its AC terminals ' ...
    'reach Bus 3. Follow the three phase connector edges through each filter, ' ...
    'measurement and transformer to the Bus 3 network.'];
report{end+1} = ['3) A transformer nameplate voltage, winding connection and nominal MVA ' ...
    'must be checked against the actual Bus 3 side before connection changes.'];
report{end+1} = ['4) The To Workspace source table identifies only the immediate signal source. ' ...
    'A Bus Selector output must be interpreted using its OutputSignals property.'];
report{end+1} = ['5) No model modifications are made by this script. The outputs are evidence ' ...
    'for a later, separately backed-up MATLAB API repair script.'];

reportFile = fullfile(outDir,'stage1D_deep_topology_audit.txt');
fid = fopen(reportFile,'w');
if fid < 0, error('Cannot create report file: %s',reportFile); end
fidCleanup = onCleanup(@() fclose(fid));
for ir = 1:numel(report), fprintf(fid,'%s\n',report{ir}); end

fprintf('\nIEEE STAGE 1D AUDIT COMPLETE\n');
fprintf('Output folder: %s\n',outDir);
fprintf('No Simulink model was loaded or modified.\n');
fprintf('\nShare these first:\n');
fprintf('  stage1D_deep_topology_audit.txt\n');
fprintf('  stage1D_bus3_g3_adjacency.csv\n');
fprintf('  stage1D_converter_filter_adjacency.csv\n');
fprintf('  stage1D_root_electrical_edges.csv\n');
fprintf('  stage1D_logging_signal_sources.csv\n');
fprintf('  stage1D_internal_g3_edges.csv\n');

% ============================ LOCAL FUNCTIONS ============================
function rows = localReadBlocks(doc,modelName,relXml)
    rows = {};
    nodes = doc.getElementsByTagName('Block');
    for k = 0:nodes.getLength-1
        n = nodes.item(k);
        rows(end+1,:) = {modelName,relXml,localAttr(n,'BlockType'), ...
            localClean(localAttr(n,'Name')),localAttr(n,'SID'), ...
            localAttr(n,'MaskType'),localAttr(n,'ReferenceBlock'), ...
            strjoin(localReadProperties(n),' | ')}; %#ok<AGROW>
    end
end

function rows = localReadEdges(doc,modelName,relXml)
    rows = {};
    nodes = doc.getElementsByTagName('Line');
    for k = 0:nodes.getLength-1
        n = nodes.item(k);
        src = localDirectProperty(n,'Src');
        dst = localDirectProperty(n,'Dst');
        sig = localDirectProperty(n,'Name');
        lineAdded = false;
        if ~isempty(src) && ~isempty(dst)
            rows(end+1,:) = {modelName,relXml,src,dst,sig,'Line'}; %#ok<AGROW>
            lineAdded = true;
        end
        branches = n.getElementsByTagName('Branch');
        for b = 0:branches.getLength-1
            br = branches.item(b);
            bdst = localDirectProperty(br,'Dst');
            if ~isempty(src) && ~isempty(bdst)
                rows(end+1,:) = {modelName,relXml,src,bdst,sig,'Branch'}; %#ok<AGROW>
            end
        end
        if ~lineAdded && branches.getLength() == 0 && (~isempty(src) || ~isempty(dst))
            rows(end+1,:) = {modelName,relXml,src,dst,sig,'UnresolvedLine'}; %#ok<AGROW>
        end
    end
end

function rows = localEnrichEdges(edges,blocks)
    rows = cell(0,15);
    for k = 1:size(edges,1)
        [srcSid,srcClass,srcPort] = localEndpointInfo(edges{k,3});
        [dstSid,dstClass,dstPort] = localEndpointInfo(edges{k,4});
        [srcName,srcType] = localBlockLabel(blocks,edges{k,2},srcSid);
        [dstName,dstType] = localBlockLabel(blocks,edges{k,2},dstSid);
        physical = localYesNo(localIsElectricalPort(srcClass) && localIsElectricalPort(dstClass));
        rows(end+1,:) = {edges{k,1},edges{k,2},srcSid,srcName,srcType, ...
            srcClass,srcPort,dstSid,dstName,dstType,dstClass,dstPort, ...
            edges{k,5},edges{k,6},physical}; %#ok<AGROW>
    end
end

function [sid,pclass,pnum] = localEndpointInfo(endpoint)
    sid = ''; pclass = ''; pnum = '';
    if isempty(endpoint), return; end
    ep = strtrim(endpoint);
    tok = regexp(ep,'^(\d+)#([^:]+):?(\d+)?$','tokens','once');
    if ~isempty(tok)
        sid = tok{1};
        if numel(tok) >= 2, pclass = tok{2}; end
        if numel(tok) >= 3, pnum = tok{3}; end
        return;
    end
    tok = regexp(ep,'^(\d+)::(\d+)#([^:]+):?(\d+)?$','tokens','once');
    if ~isempty(tok)
        sid = tok{2}; pclass = tok{3};
        if numel(tok) >= 4, pnum = tok{4}; end
        return;
    end
    tok = regexp(ep,'^(\d+):(\d+)$','tokens','once');
    if ~isempty(tok), sid = tok{1}; pclass = 'port'; pnum = tok{2}; end
end

function tf = localIsElectricalPort(pclass)
    tf = ~isempty(regexpi(pclass,'^(lconn|rconn|conn|pconn|conserving)$','once'));
end

function [name,btype] = localBlockLabel(blocks,relXml,sid)
    name = 'UNRESOLVED_ENDPOINT'; btype = '';
    if isempty(sid), name = 'UNPARSED_ENDPOINT'; return; end
    if isempty(blocks), return; end
    idx = find(strcmp(blocks(:,2),relXml) & strcmp(blocks(:,5),sid),1,'first');
    if ~isempty(idx)
        name = blocks{idx,4}; btype = blocks{idx,3};
    else
        name = ['INTERFACE_OR_UNLISTED_BLOCK_' sid];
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
        if ~isempty(nm), props{end+1} = [nm '=' localClean(val)]; end %#ok<AGROW>
    end
end

function value = localExtractProperty(props,wanted)
    value = '';
    if isempty(props), return; end
    tok = regexp(props,[wanted '\s*=\s*([^|]+)'],'tokens','once');
    if ~isempty(tok), value = strtrim(tok{1}); end
end

function value = localDirectProperty(node,wanted)
    value = '';
    kids = node.getChildNodes();
    for k = 0:kids.getLength-1
        child = kids.item(k);
        if child.getNodeType() == 1 && strcmp(char(child.getNodeName()),'P')
            if strcmp(localAttr(child,'Name'),wanted)
                try, value = localClean(char(child.getTextContent())); catch, value = ''; end
                return;
            end
        end
    end
end

function value = localAttr(node,wanted)
    value = '';
    try
        if node.hasAttribute(wanted), value = localClean(char(node.getAttribute(wanted))); end
    catch
        value = '';
    end
end

function value = localClean(value)
    if isempty(value), value = ''; return; end
    value = strrep(value,char(13),' ');
    value = strrep(value,char(10),' ');
    value = strtrim(value);
end

function answer = localYesNo(tf)
    if tf, answer = 'YES'; else, answer = 'NO'; end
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
        try, rmdir(folder,'s'); catch, warning('Could not remove temporary folder: %s',folder); end
    end
end
