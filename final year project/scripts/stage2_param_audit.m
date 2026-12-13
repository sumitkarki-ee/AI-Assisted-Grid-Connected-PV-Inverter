clc;
%% STAGE 2 PARAMETER AUDIT - Extract generator/transformer/solver parameters (targeted)
rootDir = 'D:\Projects\final year project';
outDir = fullfile(rootDir,'audit','stage2');
if ~isfolder(outDir), mkdir(outDir); end
fid = fopen(fullfile(outDir,'stage2_parameter_audit.txt'),'w');
wf = @(varargin) fprintf(fid, varargin{:});

modelNames = {'WSCC01','finalmodel1','finalmodel2','finalmodel3'};
for mi = 1:numel(modelNames)
    mdl = modelNames{mi};
    slx = fullfile(rootDir,'models',[mdl '.slx']);
    if ~isfile(slx), continue; end
    if bdIsLoaded(mdl), close_system(mdl, 0); end
    try, load_system(slx); catch, end
end

machines = { ...
    'WSCC01/G1/G1','WSCC01/G2/G2','WSCC01/G3/G3', ...
    'finalmodel1/G1/G1','finalmodel1/G3/G3', ...
    'finalmodel2/G1/G1','finalmodel2/G3/G3', ...
    'finalmodel3/G1/G1','finalmodel3/G3/G3'};
transformers = { ...
    'WSCC01/18KV//230KV\n 6.25 %Z', ...
    'finalmodel1/18KV//230KV\n 6.25 %Z', ...
    'finalmodel2/18KV//230KV\n 6.25 %Z', ...
    'finalmodel3/18KV//230KV\n 6.25 %Z', ...
    'finalmodel1/Three-Phase Transformer (Two Windings)', ...
    'finalmodel2/Three-Phase Transformer (Two Windings)', ...
    'finalmodel3/Three-Phase Transformer (Two Windings)'};

for mi = 1:numel(machines)
    p = machines{mi};
    if getSimulinkBlockHandle(p) == -1
        wf('MACHINE %s: NOT FOUND\n', p); continue;
    end
    wf('\nMACHINE: %s\n', p);
    try, mp = get_param(p,'MaskParameters'); catch, mp = []; end
    for k = 1:numel(mp)
        wf('  %s = %s\n', mp{k}.Name, mp{k}.Value);
    end
    % also block params
    bp = {'NominalPower','NominalVoltage','Inertia','Damping','Pmin','Pmax','Qmin','Qmax'};
    for k = 1:numel(bp)
        try, v = get_param(p,bp{k}); wf('  BP %s = %s\n', bp{k}, v); catch, end
    end
end

for mi = 1:numel(transformers)
    p = transformers{mi};
    if getSimulinkBlockHandle(p) == -1
        wf('\nTRANSFORMER %s: NOT FOUND\n', p); continue;
    end
    wf('\nTRANSFORMER: %s\n', p);
    try, mp = get_param(p,'MaskParameters'); catch, mp = []; end
    for k = 1:numel(mp)
        wf('  %s = %s\n', mp{k}.Name, mp{k}.Value);
    end
end
for mi = 1:numel(modelNames)
    mdl = modelNames{mi};
    if bdIsLoaded(mdl), close_system(mdl, 0); end
end
fclose(fid);
fprintf('DONE\n');