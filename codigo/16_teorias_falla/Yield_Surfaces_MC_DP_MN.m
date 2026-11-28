%% Programa para graficar las superficies de falla de los criterios de
%% von Mises, Tresca, Mohr-Coulomb, Drucker-Prager y Matsuoka-Nakai

%% parámetros del gráfico
COLOR = 'r';  % color del gráfico
n     = 8;    % número de divisiones por plano
m     = 2*n;  % número de divisiones de la componente hidrostática

%% se especifica el tipo de criterio de fluencia/falla a dibujar
VON_MISES      = 1;
TRESCA         = 2;
MOHR_COULOMB   = 3;
DRUCKER_PRAGER = 4;
MATSUOKA_NAKAI = 5;

modelo = MATSUOKA_NAKAI;

%% se activa el lienzo, de modo que se pueda sobrescribir en él
hold on;

%% parámetros material dúctil (von Mises, Tresca)
fy  =  5; % [MPa]      esfuerzo de fluencia

%% parámetros material frágil (Mohr-Coulomb, Drucker-Prager, Matsuoka-Nakai)
c   =  2; % [MPa]      cohesión
phi = 20; % [grados]   ángulo de fricción

%% se calcula el ángulo de Lode (y se repite por la propiedad de simetría)
th  = linspace(0, 60, n);
th_ = [ th th(end-1:-1:2) th th(end-1:-1:2) th th(end-1:-1:1) ];

%% se calcula la componente hidrostática
if (modelo == VON_MISES) || ... 
   (modelo == TRESCA)    || ...
   (modelo == MOHR_COULOMB   && phi == 0) || ...
   (modelo == DRUCKER_PRAGER && phi == 0)    
    % en este caso cotd(phi) se vuelve infinito; 
    % si modelo == MOHR_COULOMB   con c=fy/2 y phi=0, se grafica TRESCA
    % si modelo == DRUCKER_PRAGER con c=fy/2 y phi=0, se grafica VON MISES
    xi_ = linspace(-10, 10, m);
else    
    xi_ = linspace(-10, sqrt(3)*c*cotd(phi), m); % ver figura (*\ref{fig:MC_perfil_meridional}*)
end

%% Se calculan theta y xi
[theta, xi] = meshgrid(th_, xi_);

%% se calcula el radio rho de la superficie de fluencia a graficar
switch modelo
    case VON_MISES
        rho = rho_von_mises(fy, m, n);
    case TRESCA
        rho = rho_tresca(theta, fy);
    case MOHR_COULOMB
        rho = rho_mohr_coulomb(theta, xi, c, phi);
    case DRUCKER_PRAGER        
        rho = rho_drucker_prager(xi, c, phi, 'vertices_mayores');
    case MATSUOKA_NAKAI
        rho = rho_matsuoka_nakai(th_, xi, c, phi, m, n);
    otherwise
        error('Criterio desconocido')
end

%% se convierte la coordenada cilíndrica de HW a los esfuerzos principales
theta = linspace(0, 360, 6*n-5);  % 6*n-5 = length(th_)
s1    = xi/sqrt(3) + sqrt(2/3)*rho.*cosd(theta      );
s2    = xi/sqrt(3) + sqrt(2/3)*rho.*cosd(theta - 120); % ecuaciones ((*\ref{eq:HW_to_s1s2s3}*))
s3    = xi/sqrt(3) + sqrt(2/3)*rho.*cosd(theta + 120);

%% se dibuja la superficie de fluencia
surf(s1,s2,s3, 'FaceColor',COLOR, 'FaceAlpha',0.2);

% se colocan los ejes
quiver3(0,0,0, 10,  0,  0, 'LineWidth',2); text(10,  0,  0, '\sigma_1');
quiver3(0,0,0,  0, 10,  0, 'LineWidth',2); text( 0, 10,  0, '\sigma_2');
quiver3(0,0,0,  0,  0, 10, 'LineWidth',2); text( 0,  0, 10, '\sigma_3');

% y el eje hidrostático
line([-10 10], [-10 10], [-10 10], 'LineWidth',2, 'Color', 'r'); 
text(10, 10, 10, 'eje hidrostático');

axis equal tight
box on
grid on

function rho = rho_von_mises(fy, m, n)
    %% se utiliza la ecuación ((*\ref{eq:frhotxi_fy}*))
    rho = repmat(sqrt(2/3)*fy, m, 6*n-5);
end

function rho = rho_tresca(theta, fy)
    %% se utiliza la ecuación ((*\ref{eq:f_rho_Tresca}*))
    rho = sqrt(2)*fy./(2*sind(theta + 60));
end

function rho = rho_mohr_coulomb(theta, xi, c, phi)
    %% se utiliza la ecuación ((*\ref{eq:MCconHWcilindricalcoord}*))
    num = sqrt(2)*(c*cosd(phi) - (xi/sqrt(3))*sind(phi));
    den = sind(theta + 60) + sind(phi)*cosd(theta + 60)/sqrt(3);
    rho = num./den;
end

function rho = rho_drucker_prager(xi, c, phi, tipo)
    %% se utiliza la ecuación ((*\ref{eq:fxithetarho_DruckerPrager}*))
    switch tipo 
        case 'vertices_mayores'
            % pasando por vértices mayores, ecuación ((*\ref{eq:DP_vert_mayores}*))
            A = 6*c*cosd(phi)/(sqrt(3)*(3 - sind(phi)));
            B = 2*sind(phi)/(sqrt(3)*(3 - sind(phi)));
        case 'vertices_menores'
            % pasando por vértices menores, ecuación ((*\ref{eq:DP_vert_menores}*))
            A = 6*c*cosd(phi)/(sqrt(3)*(3 + sind(phi)));
            B = 2*sind(phi)/(sqrt(3)*(3 + sind(phi)));
        otherwise
            error('Tipo debe ser "vertices_mayores" o "vertices_menores"')
    end
    rho = sqrt(2)*A - sqrt(6)*B*xi; % ecuación ((*\ref{eq:fI1J2J3_DruckerPrager}*))
end

function rho = rho_matsuoka_nakai(th_, xi, c, phi, m, n)
    %% se utiliza la ecuación ((*\ref{eq:MatsuokaNakai_pol1}*))
    rho = zeros(m, 6*n-5);
    s0  = c*cotd(phi);
    kMN = (9 - sind(phi)^2)/(1 - sind(phi)^2); % ecuación ((*\ref{eq:kMNphi}*))
    cos3theta = cosd(3*th_);
    for i = 1:m
        for j = 1:6*n-5
            % se calculan los coeficientes c0 y c2 ((*\ref{eq:coef_c1c2c3c4_MN}*))
            c0 =  sqrt(3)*(kMN - 9)*(xi(i,j) - sqrt(3)*s0)^3/9;
            c2 = -sqrt(3)*(kMN - 3)*(xi(i,j) - sqrt(3)*s0)/6;

            % se corrigen los errores de cálculo en los coeficientes
            if abs(c0) < 1e-9, c0 = 0; end
            if abs(c2) < 1e-9, c2 = 0; end

            if abs(cos3theta(j)) < 1e-9 % ecuación ((*\ref{eq:rho_MN_cos3t_0}*))
                rho(i,j) = sqrt(-c0/c2);
            else
                % se calcula el coeficiente c3 ((*\ref{eq:coef_c1c2c3c4_MN}*))
                c3 =  sqrt(6)*kMN*cos3theta(j)/18;

                % se calculan las raíces del polinomio ((*\ref{eq:MatsuokaNakai_pol1}*))
                sol = roots([c3 c2 0 c0]);
    
                % como rho debe ser un número mayor o igual a cero, se 
                % desechan las raíces negativas
                sol(sol < 0) = NaN;
    
                % y de las raíces que quedan se escoge la menor, ya que
                % sería el valor de rho mas pequeño que produciría la
                % rotura del material
                rho(i,j) = min(sol, [], 'omitnan');
            end
        end
    end
end