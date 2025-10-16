
% scaffold_process_subjects.m
% Description: Loads STL files by subject and processes them based on user-defined selection and output headers (CSA + VOL).
% Windows-compatible version
%% Setup Paths - Windows compatible
stl_root = 'Z:\Processing\Neck\Neck_2023';
master_xlsx = 'Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\Function_Controls\Master_subject_selector.xlsx';
sheet_subjects = 'subject_select';
sheet_stlselect = 'stl_select';
output_dir = 'Z:\Processing\Neck\Jaron_Larson\Automatic_CSA_Files\Output_Files';
t_full_loop = tic; % Start full loop time
%% Diagnostic: Check file access
fprintf('Checking file access...\n');
if exist(master_xlsx, 'file')
 fprintf('✓ Excel file found\n');
 file_info = dir(master_xlsx);
 fprintf(' File size: %.2f MB\n', file_info.bytes/1024/1024);
else
 error('✗ Excel file NOT found at: %s', master_xlsx);
end
%% Load Subject List
try
 fprintf('Reading subject data...\n');
 subj_table = readtable(master_xlsx, 'Sheet', sheet_subjects, 'ReadVariableNames', false);
 subject_ids = subj_table{2:end, 2};
 import_flags = subj_table{2:end, 3};
 if iscell(import_flags)
 valid_subjects = find(strcmpi(import_flags, 'TRUE') | strcmpi(import_flags, '1') | ...
 cellfun(@(x) isnumeric(x) && x == 1, import_flags));
 else
 valid_subjects = find(import_flags == 1);
 end
 fprintf('✓ Found %d subjects marked for import\n', numel(valid_subjects));
catch ME
 error('Failed to read subject list: %s', ME.message);
end
%% Load STL Selection Headers and Flags
try
 fprintf('Reading STL headers and selection flags...\n');
 [~, ~, raw_data] = xlsread(master_xlsx, sheet_stlselect, 'A1:X2');
 all_headers = raw_data(1,2:end);
 all_flags = raw_data(2,2:end);
 non_empty_mask = ~cellfun(@isempty, all_headers);
 headers_raw = all_headers(non_empty_mask);
 select_flags = all_flags(non_empty_mask);
 headers_raw = cellfun(@char, headers_raw, 'UniformOutput', false);
 select_flags_numeric = false(size(select_flags));
 for i = 1:length(select_flags)
 flag = select_flags{i};
 if iscell(flag) && ~isempty(flag)
 flag = flag{1};
 end
 if isequal(flag, 1)
 select_flags_numeric(i) = true;
 end
 end
 selected_mask = select_flags_numeric;
 full_headers = headers_raw(selected_mask);
 fprintf('✓ Found %d selected STL headers\n', length(full_headers));
catch ME
 error('Failed to load STL headers: %s', ME.message);
end
stl_base_names = unique(regexprep(full_headers, '(_CSA)$', '', 'ignorecase'));
allResults = {};
header_map = containers.Map;
fprintf('🔍 STL matching will use the following muscle base names:\n');
disp(stl_base_names');
for idx = 1:length(valid_subjects)
 % === MEMORY MANAGEMENT & STATE RESET ===
 clear functions; % Clear persistent MEX function state
 clearvars -except valid_subjects subject_ids stl_root stl_base_names ...
 allResults header_map idx output_dir t_full_loop; % Keep only essential vars
 rng('shuffle'); % Reset random number generator
 % pack; % Defragment memory - not available in all MATLAB versions
 
 row = valid_subjects(idx);
 subject_id = subject_ids{row};
 if isnumeric(subject_id), subject_id = num2str(subject_id); end
 stl_folder = fullfile(stl_root, subject_id, sprintf('%s_Muscles_STLs', subject_id));
 if ~isfolder(stl_folder)
 warning('Missing folder: %s', stl_folder);
 continue;
 end
 fprintf('\n[%d/%d] Subject: %s\n', idx, length(valid_subjects), subject_id);
 all_stls = dir(fullfile(stl_folder, '*.stl'));
 [~, unique_idx] = unique(lower({all_stls.name}));
 all_stls = all_stls(unique_idx);
 subject_row = containers.Map;
 subject_row('SubjectID') = subject_id;
 for s = 1:length(all_stls)
 stl_name = all_stls(s).name;
 stl_path = fullfile(stl_folder, stl_name);
 stl_name_lower = lower(stl_name);
 base_match = '';
 for h = 1:length(stl_base_names)
 if contains(stl_name_lower, lower(stl_base_names{h}))
 base_match = stl_base_names{h};
 break;
 end
 end
 if isempty(base_match)
 fprintf(' Skipped (no match): %s\n', stl_name);
 continue;
 end
 try
 % === CLEAR VARIABLES BEFORE PROCESSING ===
 clear faces vertices binVol centerline_vol skel fv; % Clear large arrays
 
 fv = stlread(stl_path);
 faces = fv.ConnectivityList;
 vertices = fv.Points;
 
 % Keep stl_info as is (for .fig saving)
 stl_info.subject_id = subject_id;
 stl_info.stl_base_name = base_match;
 
 CSA = get_CSA(faces, vertices, stl_info);
 VOL = get_VOL(faces, vertices);
 
 fprintf(' ✓ %s -> CSA=%.2f mm², VOL=%.2f mm³\n', base_match, CSA, VOL);
 subject_row(sprintf('%s_CSA', base_match)) = CSA;
 subject_row(sprintf('%s_VOL', base_match)) = VOL;
 header_map(sprintf('%s_CSA', base_match)) = true;
 header_map(sprintf('%s_VOL', base_match)) = true;
 
 % === CLEAR VARIABLES AFTER PROCESSING ===
 clear faces vertices binVol centerline_vol skel fv CSA VOL; % Clean up immediately
 
 catch ME
 warning(' ✗ Error reading %s: %s', stl_name, ME.message);
 end
 end
 allResults{end+1, 1} = subject_row;
 
 % === PERIODIC PROGRESS UPDATES ===
 if mod(idx, 10) == 0
 fprintf('Progress: %d/%d subjects completed (%.1f%%)\n', ...
 idx, length(valid_subjects), 100*idx/length(valid_subjects));
 end
end
%% Compile Output - Separate CSA and VOL
fprintf('\nCompiling Excel output...\n');
if isempty(allResults)
 warning('No results to write. Check your data paths and subject selection.');
 return;
end
headers_all = sort(keys(header_map));
headers_CSA = ['SubjectID', headers_all(contains(headers_all, '_CSA'))];
headers_VOL = ['SubjectID', headers_all(contains(headers_all, '_VOL'))];
matrix_CSA = cell(size(allResults,1)+1, length(headers_CSA));
matrix_VOL = cell(size(allResults,1)+1, length(headers_VOL));
matrix_CSA(1,:) = headers_CSA;
matrix_VOL(1,:) = headers_VOL;
for r = 1:size(allResults,1)
 row_map = allResults{r};
 for c = 1:length(headers_CSA)
 key = headers_CSA{c};
 if isKey(row_map, key)
 matrix_CSA{r+1, c} = row_map(key);
 else
 matrix_CSA{r+1, c} = [];
 end
 end
 for c = 1:length(headers_VOL)
 key = headers_VOL{c};
 if isKey(row_map, key)
 matrix_VOL{r+1, c} = row_map(key);
 else
 matrix_VOL{r+1, c} = [];
 end
 end
end
%% Write Output File to Two Sheets
timestamp = datestr(now, 'yyyymmdd_HHMM');
output_file = fullfile(output_dir, sprintf('STL_Analysis_Output_%s.xlsx', timestamp));
try
 writematrix(matrix_CSA, output_file, 'Sheet', 'sheet_CSA');
 writematrix(matrix_VOL, output_file, 'Sheet', 'sheet_VOL');
 fprintf('✅ Output saved to: %s\n', output_file);
catch ME
 csv_file = strrep(output_file, '.xlsx', '.csv');
 try
 writecell(matrix_CSA, strrep(csv_file, '.csv', '_CSA.csv'));
 writecell(matrix_VOL, strrep(csv_file, '.csv', '_VOL.csv'));
 fprintf('!! Excel write failed, saved as CSV instead.\n');
 catch ME2
 error('Both Excel and CSV write failed: %s', ME2.message);
 end
end
fprintf('Total loop time: %.2f seconds\n', toc(t_full_loop));
fprintf('\n🎉 Processing complete (CSA + VOL split to two sheets)!\n')
