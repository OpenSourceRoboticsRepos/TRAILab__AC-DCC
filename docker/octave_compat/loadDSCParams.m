function params_struct = loadDSCParams(filename)
% Octave shim shadowing loaders/loadDSCParams.m. Same output structure, but parses the
% file line by line: Octave's textscan(fid, fmt, 1, 'delimiter', ',') does not stop at the
% end of a short '4dof' line (9 fields read with the 13-field 6dof format) and swallows the
% following '6dof' line, so the last static camera was lost ("mismatch between number of
% links and camera parameters").
fid = fopen(filename);
tline = fgetl(fid);
while ~strcmp(strtrim(tline),'start:'), tline = fgetl(fid); end
[type, v] = parse_line(fgetl(fid));
if strcmp(type,'mdh')
  params_struct(1).params = v(1:6); params_struct(1).offset = v(7);
  params_struct(1).opt = v(8:13); params_struct(1).bounds = v(14:15);
  params_struct(1).type = 'mdh';
else
  params_struct(1).params = v(1:6); params_struct(1).opt = v(7:12);
  params_struct(1).type = '6dof';
end
n = sscanf(fgetl(fid), '%d');
for i=1:n
  [~, v] = parse_line(fgetl(fid));
  params_struct(i+1).params = v(1:4); params_struct(i+1).offset = v(5);
  params_struct(i+1).opt = v(6:9); params_struct(i+1).bounds = v(10:11);
  params_struct(i+1).type = 'dh';
end
k = 1 + n;
while true
  tline = fgetl(fid);
  if ~ischar(tline), break; end
  tline = strtrim(tline);
  if isempty(tline), continue; end
  if strncmp(tline,'end:',4), break; end
  [type, v] = parse_line(tline);
  k = k + 1;
  if strcmp(type,'4dof')
    params_struct(k).params = v(1:4); params_struct(k).opt = v(5:8); params_struct(k).type = '4dof';
  elseif strcmp(type,'6dof')
    params_struct(k).params = v(1:6); params_struct(k).opt = v(7:12); params_struct(k).type = '6dof';
  end
end
fclose(fid);
end

function [type, v] = parse_line(tline)
c = strfind(tline, ',');
type = strtrim(tline(1:c(1)-1));
v = sscanf(strrep(tline(c(1)+1:end), ',', ' '), '%f')';
end
