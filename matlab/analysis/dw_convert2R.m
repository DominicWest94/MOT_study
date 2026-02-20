
% Convert to table
myTable = array2table(R_specComb_null);
% Save the table to a CSV file
writetable(dataTable, 'dataForR_new2.csv');
