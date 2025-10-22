function output = rotate_pointcloud(coordinates,source_vector,target_vector,center)
if nargin==3
    center = zeros(1,3);
end
    source_vector = points2vector(source_vector);
    target_vector = points2vector(target_vector);
    center = center(:)';
    v = cross(points2vector(source_vector),points2vector(target_vector));
    vx = [0 -v(3) v(2);v(3) 0 -v(1);-v(2) v(1) 0];    
    if size(coordinates,2)>3
        center = repmat([0,center(:,end-2:end)],size(coordinates,1),1);    
    else
         center = repmat(center(:,end-2:end),size(coordinates,1),1);    
    end
    coordinates = coordinates - center;
    output = ((eye(3) + vx + vx^2*(1-dot(source_vector,target_vector))/norm(v)^2)*coordinates(:,end-2:end)')' + center(:,end-2:end);
    if size(coordinates,2)>3
        output = [coordinates(:,1),output];
    end
end

function output = points2vector(varargin)
if nargin == 1 && size(varargin{1},1)>1
    point_2 = varargin{1}(2,:);
    point_1 = varargin{1}(1,:);
elseif length(varargin) == 2
    point_1 = varargin{1};
    point_2 = varargin{end};
elseif  nargin == 1 && size(varargin{1},1)==1
    point_1 = zeros(1,3);
    point_2 = varargin{1};
else
    error('Vector input violation. Use two points or a matrix!');
end
point_1 = point_1(:,end-2:end);
point_2 = point_2(:,end-2:end);
output = diff([point_2;point_1])./norm(diff([point_2;point_1]));
end