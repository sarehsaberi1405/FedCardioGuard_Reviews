function S = summarize(T,C)
S.Rows = height(T);
S.Subjects = numel(unique(string(T.SubjectID)));
S.SubjectIDs = unique(string(T.SubjectID));
S.ClassCounts = groupsummary(T,'StateLabel');
S.ScenarioCounts = groupsummary(T,'Scenario');
S.WindowLengthSeconds = C.Window.LengthSeconds;
S.WindowStepSeconds = C.Window.StepSeconds;
S.CalibrationWindowsPerSubject = C.Calibration.InitialRestWindows;
S.NoiseFiltering = logical(C.Signal.UseNoiseFiltering);
S.Resampling = logical(C.Signal.UseResampling);
if ismember('KnownConstraintFlag',T.Properties.VariableNames)
    S.KnownConstraintWindows = sum(T.KnownConstraintFlag>0);
    S.IncompleteProtocolWindows = sum(T.IncompleteProtocol>0);
    S.SplitSessionWindows = sum(T.SplitSession>0);
else
    S.KnownConstraintWindows = 0;
    S.IncompleteProtocolWindows = 0;
    S.SplitSessionWindows = 0;
end
end
