Helper Code to Open Visualizations later (open_figs_by_filter.m)
% open_figs_by_filter_script.m
% Description: Standalone script to open .fig files by Subject ID or name filter
%% USER SETTINGS
fig_folder = 'Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\STL_CSA_MODEL\Figures';
subject_id_filter = 'HF4499'; % e.g. 'HF4499' or leave '' to match all
filename_ends_with = ''; % e.g. '_CSA.fig', '_VOL.fig', or leave '' to match all
%% SCRIPT START
fprintf('Searching in folder: %s\n', fig_folder);
% Verify folder exists
if ~isfolder(fig_folder)
 error('Folder not found: %s', fig_folder);
end
% Collect and filter files
fig_files = dir(fullfile(fig_folder, '*.fig'));
subj_filter = lower(subject_id_filter);
end_filter = lower(filename_ends_with);
to_open = [];
for i = 1:length(fig_files)
 f_name = lower(fig_files(i).name);
 match_subj = isempty(subj_filter) || contains(f_name, subj_filter);
 match_end = isempty(end_filter) || endsWith(f_name, end_filter);
 if match_subj && match_end
 to_open = [to_open; fig_files(i)];
 end
end
% Open filtered files
if isempty(to_open)
 fprintf('❌ No matching .fig files found with current filters.\n');
else
 fprintf('✅ Opening %d .fig file(s)...\n', length(to_open));
 for i = 1:length(to_open)
 fig_path = fullfile(fig_folder, to_open(i).name);
 fprintf(' [%d/%d] Opening: %s\n', i, length(to_open), to_open(i).name);
 try
 openfig(fig_path, 'new', 'visible');
 catch ME
 fprintf('⚠️ Failed to open %s — %s\n', to_open(i).name, ME.message);
 end
 pause(1.2); % Delay to avoid GUI overload
 end
end
