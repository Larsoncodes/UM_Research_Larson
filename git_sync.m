function git_sync(msg)
% GIT_SYNC Quickly pull, commit, and push MATLAB work to GitHub
if nargin < 1
    msg = 'Update from MATLAB';
end
!git pull
!git add .
cmd = sprintf('!git commit -m "%s" || echo no changes', msg);
eval(cmd);
!git push
disp('✅ Sync complete.');
end
