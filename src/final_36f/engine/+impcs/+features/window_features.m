function r = window_features(S)
r = struct;
r = add_basic(r,'BVP',S.BVP,true);
r = add_basic(r,'EDA',S.EDA,true);
r.EDA_slope = slope_value(S.EDA);
r = add_basic(r,'TEMP',S.TEMP,false);
r.TEMP_slope = slope_value(S.TEMP);
if isempty(S.ACC)
    acc = nan(0,3);
else
    acc=S.ACC; if size(acc,2)<3, acc(:,3)=NaN; end
end
for axis=1:3
    axisName = char('x'+axis-1);
    r.(['ACC_' axisName '_mean'])=mean(acc(:,axis),'omitnan');
    r.(['ACC_' axisName '_std'])=std(acc(:,axis),0,'omitnan');
end
mag=sqrt(sum(acc.^2,2));
r.ACC_mag_mean=mean(mag,'omitnan'); r.ACC_mag_std=std(mag,0,'omitnan');
r.ACC_mag_energy=mean(mag.^2,'omitnan');
r = add_basic(r,'HR',S.HR,false);
ibi=S.IBI;
if isempty(ibi), ibi=NaN; end
r.IBI_mean=mean(ibi,'omitnan'); r.IBI_std=std(ibi,0,'omitnan');
r.IBI_count=sum(isfinite(ibi));
ibi=ibi(isfinite(ibi));
if numel(ibi)>=2, r.IBI_rmssd=sqrt(mean(diff(ibi).^2)); else, r.IBI_rmssd=NaN; end
end

function r=add_basic(r,prefix,x,withEnergy)
x=x(:); x=x(isfinite(x));
if isempty(x), x=NaN; end
r.([prefix '_mean'])=mean(x,'omitnan');
r.([prefix '_std'])=std(x,0,'omitnan');
r.([prefix '_min'])=min(x,[],'omitnan');
r.([prefix '_max'])=max(x,[],'omitnan');
r.([prefix '_range'])=r.([prefix '_max'])-r.([prefix '_min']);
if withEnergy, r.([prefix '_energy'])=mean(x.^2,'omitnan'); end
end

function value=slope_value(x)
x=x(:); keep=isfinite(x); x=x(keep);
if numel(x)<2, value=NaN; else, p=polyfit((1:numel(x))',x,1); value=p(1); end
end

