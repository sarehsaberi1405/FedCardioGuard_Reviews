function A = calibration_audit(F,C)
A=F(:,{'HeldSubject','HeldCalibrationRows','PersonalProfileAvailable'});
A.RequestedInitialWindows=repmat(C.Calibration.InitialRestWindows,height(A),1);
A.CalibrationEnabled=repmat(logical(C.Calibration.UseCalibration),height(A),1);
end

