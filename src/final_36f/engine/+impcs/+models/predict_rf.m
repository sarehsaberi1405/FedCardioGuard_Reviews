function [P,classNames] = predict_rf(M,T,names,expected)
assert(isequal(string(names),string(M.Names)),'IMPCS:FeatureMismatch','Model feature order changed.');
X=T{:,cellstr(names)}; X=fillmissing(X,'constant',M.Median);
[~,score]=predict(M.Model,X);
modelClasses=string(M.Model.ClassNames); P=zeros(height(T),numel(expected));
for k=1:numel(expected)
    index=find(modelClasses==expected(k),1);
    if ~isempty(index), P(:,k)=score(:,index); end
end
P=max(P,0); denom=sum(P,2); denom(denom<=0)=1; P=P./denom;
classNames=expected;
end

