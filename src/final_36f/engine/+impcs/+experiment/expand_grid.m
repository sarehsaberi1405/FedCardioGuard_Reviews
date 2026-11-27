function configs = expand_grid(C)
if ~C.Grid.Enable
    configs = {C};
    return;
end
spec = {
 'Window.LengthSeconds',C.Grid.WindowLengthSeconds;
 'Window.StepSeconds',C.Grid.WindowStepSeconds;
 'Calibration.InitialRestWindows',C.Grid.InitialRestWindows;
 'Signal.UseNoiseFiltering',C.Grid.UseNoiseFiltering;
 'Calibration.UseCalibration',C.Grid.UseCalibration;
 'Features.UseFeatureSelection',C.Grid.UseFeatureSelection;
 'GRF.UseGRF',C.Grid.UseGRF;
 'GRF.SendThreshold',C.Grid.GRFSendThreshold;
 'GRF.OutputBlend',C.Grid.GRFOutputBlend;
 'P2S.StressSuspicionThreshold',C.Grid.P2SStressThreshold};
configs = {C};
for s = 1:size(spec,1)
    old = configs;
    configs = cell(0,1);
    values = spec{s,2};
    for i = 1:numel(old)
        for j = 1:numel(values)
            next = impcs.set_nested(old{i},spec{s,1},values(j));
            configs{end+1,1} = next; %#ok<AGROW>
        end
    end
end
end
