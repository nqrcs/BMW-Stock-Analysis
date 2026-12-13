clc; clear; close all;

%% 1. IMPORTAREA SI PREPROCESAREA DATELOR

T = readtable('BMW_Stock_Data_clean.csv');

fprintf('Randuri inainte de curatare: %d\n', height(T));
T = rmmissing(T);
fprintf('Randuri dupa curatare:       %d\n', height(T));
disp(T.Properties.VariableNames');
disp(head(T, 5));

%% 2. PARAMETRI STATISTICI CHEIE

vars = {'Adj_Close', 'Close', 'High', 'Low', 'Open', 'Volume'};

fprintf('\n=== STATISTICI DESCRIPTIVE ===\n');
fprintf('%-12s %10s %10s %10s %10s %12s\n', ...
    'Variabila', 'Medie', 'Mediana', 'Std Dev', 'Range', 'Skewness');
fprintf('%s\n', repmat('-', 1, 68));

for i = 1:length(vars)
    col = T.(vars{i});
    fprintf('%-12s %10.3f %10.3f %10.3f %10.3f %12.4f\n', ...
        vars{i}, mean(col), median(col), std(col), range(col), skewness(col));
end

%% 3. BOXPLOT - Variabila Close

figure('Name', '3. Boxplot Close', 'NumberTitle', 'off');
boxplot(T.Close);
title('Distributia variabilei Close (Pret de inchidere BMW)', 'FontSize', 14);
ylabel('Pret (EUR)', 'FontSize', 12);
grid on;

q1      = quantile(T.Close, 0.25);
q3      = quantile(T.Close, 0.75);
iqr_val = q3 - q1;
lim_low = q1 - 1.5 * iqr_val;
lim_up  = q3 + 1.5 * iqr_val;
n_out   = sum(T.Close < lim_low | T.Close > lim_up);

fprintf('\n=== BOXPLOT (Close) ===\n');
fprintf('Medie:   %.3f EUR\n', mean(T.Close));
fprintf('Mediana: %.3f EUR\n', median(T.Close));
fprintf('Q1 = %.3f | Q3 = %.3f | IQR = %.3f\n', q1, q3, iqr_val);
fprintf('Limita inferioara outlieri: %.3f EUR\n', lim_low);
fprintf('Limita superioara outlieri: %.3f EUR\n', lim_up);
fprintf('Numar outlieri: %d\n', n_out);

%% 4. HISTOGRAMA - Variabila Close

figure('Name', '4. Histograma Close', 'NumberTitle', 'off');
histogram(T.Close, 40, 'FaceColor', [0.2 0.4 0.8], 'EdgeColor', 'white');
title('Histograma pretului de inchidere (Close) - BMW Stock', 'FontSize', 14);
xlabel('Pret (EUR)', 'FontSize', 12);
ylabel('Frecventa', 'FontSize', 12);
grid on;

fprintf('\n=== HISTOGRAMA (Close) ===\n');
fprintf('Skewness: %.4f (distributie asimetrica pozitiva)\n', skewness(T.Close));
fprintf('Kurtosis: %.4f\n', kurtosis(T.Close));

%% 5. TEOREMA LIMITEI CENTRALE

data          = T.Close;
n_esantion    = 50;
nr_esantioane = 1000;

figure('Name', '5. CLT - Distributie originala vs medii', 'NumberTitle', 'off');

subplot(1, 2, 1);
histogram(data, 40, 'FaceColor', [0.2 0.4 0.8], 'EdgeColor', 'white');
title('Distributia originala (Close)', 'FontSize', 13);
xlabel('Pret (EUR)'); ylabel('Frecventa');
grid on;

rng(42);
medii = zeros(nr_esantioane, 1);
for i = 1:nr_esantioane
    esantion = datasample(data, n_esantion, 'Replace', true);
    medii(i) = mean(esantion);
end

subplot(1, 2, 2);
histfit(medii, 40);
title(sprintf('Distributia mediilor (CLT)\nn=%d, N=%d esantioane', ...
    n_esantion, nr_esantioane), 'FontSize', 13);
xlabel('Media esantionului (EUR)'); ylabel('Frecventa');
grid on;

sgtitle('Teorema Limitei Centrale - Variabila Close', 'FontSize', 14);

fprintf('\n=== CLT ===\n');
fprintf('Media populatiei:            %.4f EUR\n', mean(data));
fprintf('Media distributiei mediilor: %.4f EUR\n', mean(medii));
fprintf('Std distributiei mediilor:   %.4f EUR\n', std(medii));
fprintf('Std teoretica (s/sqrt(n)):   %.4f EUR\n', std(data)/sqrt(n_esantion));

%% 6. ESTIMAREA PUNCTUALA

m = mean(T.Close);
s = std(T.Close);
n = length(T.Close);

fprintf('\n=== ESTIMARE PUNCTUALA (Close) ===\n');
fprintf('Medie estimata   (x-bar): %.4f EUR\n', m);
fprintf('Abatere standard (s):     %.4f EUR\n', s);
fprintf('Dimensiune esantion (n):  %d\n', n);

%% 7. INTERVAL DE INCREDERE 95%

alpha    = 0.05;
t_critic = tinv(1 - alpha/2, n - 1);
lim_inf  = m - t_critic * s / sqrt(n);
lim_sup  = m + t_critic * s / sqrt(n);

fprintf('\n=== INTERVAL DE INCREDERE 95%% ===\n');
fprintf('t critic (df=%d): %.4f\n', n-1, t_critic);
fprintf('Interval: [ %.4f , %.4f ] EUR\n', lim_inf, lim_sup);

%% 8. TESTAREA IPOTEZELOR STATISTICE
% H0: media Close = mu0
% H1: media Close != mu0
% Test bilateral, alpha = 0.05

n_half = floor(n / 2);
mu0    = mean(T.Close(1:n_half));

fprintf('\n=== TEST t (bilateral) ===\n');
fprintf('H0: media Close = %.4f EUR\n', mu0);
fprintf('H1: media Close ~= %.4f EUR\n', mu0);

[h, p, ci, stats] = ttest(T.Close, mu0, 'Alpha', 0.05);

fprintf('Statistica t:   %.4f\n', stats.tstat);
fprintf('p-value:        %.6f\n', p);
fprintf('Interval conf.: [%.4f , %.4f]\n', ci(1), ci(2));

if h == 1
    fprintf('Concluzie: H0 RESPINSA (p < 0.05). Media %.3f EUR difera de %.3f EUR.\n', m, mu0);
else
    fprintf('Concluzie: H0 NU este respinsa (p >= 0.05).\n');
end

%% 9. ANALIZA CORELATIILOR

X_corr   = [T.Adj_Close, T.Close, T.High, T.Low, T.Open, T.Volume];
etichete = {'Adj Close','Close','High','Low','Open','Volume'};

R = corrcoef(X_corr);

figure('Name', '9. Matricea Corelatiilor', 'NumberTitle', 'off');
imagesc(R);
colorbar;
colormap('jet');
clim([-1 1]);
title('Matricea corelatiilor - BMW Stock', 'FontSize', 14);
set(gca, 'XTick', 1:6, 'XTickLabel', etichete, ...
         'YTick', 1:6, 'YTickLabel', etichete, 'FontSize', 10);

for i = 1:6
    for j = 1:6
        text(j, i, sprintf('%.2f', R(i,j)), ...
            'HorizontalAlignment', 'center', 'FontSize', 9, ...
            'FontWeight', 'bold', 'Color', 'black');
    end
end

fprintf('\n=== CORELATII cu variabila Close ===\n');
for i = 1:6
    fprintf('Close <-> %-12s: r = %+.4f\n', etichete{i}, R(2, i));
end

%% 10. INVATARE AUTOMATA - Comparatie Decision Tree | KNN | Naive Bayes
% Eticheta: 1 = bullish (Close > Open), 0 = bearish
% Predictori: Open, High, Low, Volume

label = T.Close > T.Open;
X_ml  = [T.Open, T.High, T.Low, T.Volume];

fprintf('\n=== CLASIFICARE ML ===\n');
fprintf('Bullish: %d (%.1f%%) | Bearish: %d (%.1f%%)\n', ...
    sum(label), 100*mean(label), sum(~label), 100*mean(~label));

rng(42);
cv      = cvpartition(length(label), 'HoldOut', 0.3);
X_train = X_ml(training(cv), :);
Y_train = label(training(cv));
X_test  = X_ml(test(cv), :);
Y_test  = label(test(cv));

fprintf('Antrenare: %d | Testare: %d\n\n', sum(training(cv)), sum(test(cv)));

% --- MODEL 1: Decision Tree ---
model_dt  = fitctree(X_train, Y_train, 'MaxNumSplits', 10);
pred_dt   = predict(model_dt, X_test);
acc_dt    = sum(pred_dt == Y_test) / length(Y_test);
tp = sum(pred_dt==1 & Y_test==1); fp = sum(pred_dt==1 & Y_test==0);
fn = sum(pred_dt==0 & Y_test==1);
prec_dt = tp/max(tp+fp,1); rec_dt = tp/max(tp+fn,1);
f1_dt   = 2*prec_dt*rec_dt/max(prec_dt+rec_dt,1e-9);

% --- MODEL 2: KNN (k=5) ---
mu_tr = mean(X_train); sd_tr = std(X_train);
X_train_n = (X_train - mu_tr) ./ sd_tr;
X_test_n  = (X_test  - mu_tr) ./ sd_tr;
model_knn = fitcknn(X_train_n, Y_train, 'NumNeighbors', 5, 'Standardize', false);
pred_knn  = predict(model_knn, X_test_n);
acc_knn   = sum(pred_knn == Y_test) / length(Y_test);
tp = sum(pred_knn==1 & Y_test==1); fp = sum(pred_knn==1 & Y_test==0);
fn = sum(pred_knn==0 & Y_test==1);
prec_knn = tp/max(tp+fp,1); rec_knn = tp/max(tp+fn,1);
f1_knn   = 2*prec_knn*rec_knn/max(prec_knn+rec_knn,1e-9);

% --- MODEL 3: Naive Bayes ---
model_nb = fitcnb(X_train, Y_train);
pred_nb  = predict(model_nb, X_test);
acc_nb   = sum(pred_nb == Y_test) / length(Y_test);
tp = sum(pred_nb==1 & Y_test==1); fp = sum(pred_nb==1 & Y_test==0);
fn = sum(pred_nb==0 & Y_test==1);
prec_nb = tp/max(tp+fp,1); rec_nb = tp/max(tp+fn,1);
f1_nb   = 2*prec_nb*rec_nb/max(prec_nb+rec_nb,1e-9);

% --- Tabel comparativ ---
fprintf('%-20s %12s %12s %12s %12s\n', 'Model','Acuratete','Precizie','Recall','F1-Score');
fprintf('%s\n', repmat('-', 1, 72));
fprintf('%-20s %10.2f%% %12.4f %12.4f %12.4f\n', 'Decision Tree', acc_dt*100,  prec_dt,  rec_dt,  f1_dt);
fprintf('%-20s %10.2f%% %12.4f %12.4f %12.4f\n', 'KNN (k=5)',     acc_knn*100, prec_knn, rec_knn, f1_knn);
fprintf('%-20s %10.2f%% %12.4f %12.4f %12.4f\n', 'Naive Bayes',   acc_nb*100,  prec_nb,  rec_nb,  f1_nb);

scores = [f1_dt, f1_knn, f1_nb];
names  = {'Decision Tree', 'KNN (k=5)', 'Naive Bayes'};
[~, best_idx] = max(scores);
fprintf('\nCel mai bun model (F1-Score): %s\n', names{best_idx});

% --- Grafic comparativ ---
figure('Name', '10. Comparatie Modele ML', 'NumberTitle', 'off');
metrici_vals = [acc_dt,  acc_knn,  acc_nb;
                prec_dt, prec_knn, prec_nb;
                rec_dt,  rec_knn,  rec_nb;
                f1_dt,   f1_knn,   f1_nb] * 100;

bar(metrici_vals);
set(gca, 'XTickLabel', {'Acuratete','Precizie','Recall','F1-Score'}, 'FontSize', 11);
legend({'Decision Tree','KNN (k=5)','Naive Bayes'}, ...
    'Location', 'southoutside', 'Orientation', 'horizontal', 'FontSize', 10);
title('Comparatie modele ML - BMW Stock', 'FontSize', 14);
ylabel('Valoare (%)');
ylim([0 110]);
grid on;

hold on;
groupwidth = min(0.8, 3/(3+1.5));
for i = 1:3
    x = (1:4) - groupwidth/2 + (2*i-1)*groupwidth/6;
    text(x, metrici_vals(:,i)' + 2, ...
        arrayfun(@(v) sprintf('%.1f', v), metrici_vals(:,i)', 'UniformOutput', false), ...
        'HorizontalAlignment', 'center', 'FontSize', 7.5, 'FontWeight', 'bold');
end
hold off;

% --- Matrici de confuzie ---
figure('Name', '10. Confuzie - Decision Tree', 'NumberTitle', 'off');
confusionchart(Y_test, pred_dt, 'Title', 'Decision Tree', ...
    'RowSummary', 'row-normalized', 'ColumnSummary', 'column-normalized');

figure('Name', '10. Confuzie - KNN', 'NumberTitle', 'off');
confusionchart(Y_test, pred_knn, 'Title', 'KNN (k=5)', ...
    'RowSummary', 'row-normalized', 'ColumnSummary', 'column-normalized');

figure('Name', '10. Confuzie - Naive Bayes', 'NumberTitle', 'off');
confusionchart(Y_test, pred_nb, 'Title', 'Naive Bayes', ...
    'RowSummary', 'row-normalized', 'ColumnSummary', 'column-normalized');

% --- Importanta predictorilor ---
figure('Name', '10. Importanta Predictorilor - Decision Tree', 'NumberTitle', 'off');
imp = predictorImportance(model_dt);
bar(imp, 'FaceColor', [0.2 0.6 0.8]);
set(gca, 'XTickLabel', {'Open','High','Low','Volume'}, 'FontSize', 11);
title('Importanta predictorilor - Decision Tree', 'FontSize', 14);
ylabel('Importanta relativa');
grid on;

fprintf('\n=== ANALIZA COMPLETA FINALIZATA ===\n');