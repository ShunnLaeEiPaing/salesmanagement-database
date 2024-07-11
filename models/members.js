const { query } = require('../database');
const { SQL_ERROR_CODE, RAISE_EXCEPTION } = require('../errors');

module.exports.isAdmin = function isAdmin(memberId) {
    const sql = `SELECT * FROM member m JOIN member_role r ON m.role=r.id WHERE m.id = $1 AND role = 2`;
    return query(sql, [memberId])
        .then(function (result) {
            const rows = result.rows;
            console.log(rows, rows.length);
            if (rows.length == 1)
                return true;
            return false;
        })
        .catch(function (error) {
            throw error;
        });
};

module.exports.retrieveByUsername = function retrieveByUsername(username) {
    const sql = 'SELECT * FROM member WHERE username = $1';
    return query(sql, [username]).then(function (result) {
        const rows = result.rows;
        return rows[0];
    });
};

module.exports.retrieveAgeGroupSpending = function retrieveAgeGroupSpending(member,gender, minTotalSpending, minMemberTotalSpending) {
    const sql = 'SELECT * FROM get_age_group_spending($1, $2, $3, $4)';

    return query(sql,[member, gender,  minTotalSpending, minMemberTotalSpending])
    .then(function(result){
        console.log(result);
        if(result.rows.length === 0){
            throw new error('No data found');
        }
        return result.rows;
    })
    .catch(function(error){
        console.log(error);
        if(error.code === SQL_ERROR_CODE.RAISE_EXCEPTION){
            throw new RAISE_EXCEPTION(error.message);
        }
        throw error;
        
    })
};

module.exports.generateCustomerLifetimeValue = function generateCustomerLifetimeValue() {
   
    const sql = 'CALL calculate_clv()'; 
    return query(sql)
        .then(function (result) {
            console.log();
            const memberSql = 'SELECT * FROM member ORDER BY id';
            return query(memberSql)
            .then(function(result){
                console.log(result.rows);
                return result.rows;
            })
            .catch(function(error){
                throw error;
            })
        })
        .catch(function (error) {
            throw error;
        });

};
