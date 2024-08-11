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

module.exports.retrieveById = function retrieveById(userId) {
    const sql = 'SELECT * FROM member WHERE id = $1';
    return query(sql, [userId])
        .then(function (result) {
            const rows = result.rows;
            if (rows.length === 0) {
                throw new Error('User not found');
            }

            return result;
        })
        .catch(function (error) {
            if (error.code === SQL_ERROR_CODE) {
                // Handle specific SQL errors if needed
            }
            // Optionally use RAISE_EXCEPTION for custom error handling
            console.error('Error:', error);
            throw error;
        })
}

module.exports.retrieveByUsername = function retrieveByUsername(username, referralCode) {
    const sql = 'SELECT * FROM member WHERE username = $1';
    return query(sql, [username])
        .then(function (result) {
            const rows = result.rows;
            if (rows.length === 0) {
                throw new Error('User not found');
            }
            const user = rows[0];
            const userId = user.id;

            return generateReferralCode(userId)
                .then(() => {
                    if (referralCode) {
                        // Apply referral code if provided
                        return applyReferralCode(userId, referralCode)
                            .then(() => user); // Return user after applying referral code
                    } else {
                        // Just return the user after generating referral code
                        return user;
                    }
                });
        })
        .catch(function (error) {
            if (error.code === SQL_ERROR_CODE) {
                // Handle specific SQL errors if needed
            }
            // Optionally use RAISE_EXCEPTION for custom error handling
            console.error('Error:', error);
            throw error; // Rethrow to propagate the error
        });
};

module.exports.retrieveAgeGroupSpending = function retrieveAgeGroupSpending(member, gender, minTotalSpending, minMemberTotalSpending) {
    const sql = 'SELECT * FROM get_age_group_spending($1, $2, $3, $4)';

    return query(sql, [member, gender, minTotalSpending, minMemberTotalSpending])
        .then(function (result) {
            console.log(result);
            if (result.rows.length === 0) {
                throw new error('No data found');
            }
            return result.rows;
        })
        .catch(function (error) {
            console.log(error);
            if (error.code === SQL_ERROR_CODE.RAISE_EXCEPTION) {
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
                .then(function (result) {
                    console.log(result.rows);
                    return result.rows;
                })
                .catch(function (error) {
                    throw error;
                })
        })
        .catch(function (error) {
            throw error;
        });

};

function applyReferralCode(userId, referralCode) {
    const sql = 'CALL apply_referral_code($1, $2)';
    return query(sql, [userId, referralCode])
        .then(() => {
            console.log('Referral code applied successfully');
        })
        .catch(function (error) {
            console.error('Error applying referral code:', error);
            throw error; // Rethrow to propagate the error
        });
}

function generateReferralCode(userId) {
    const sql = 'SELECT generate_referral_code($1)';
    return query(sql, [userId])
        .then(() => {
            console.log('Referral code generated successfully');
        })
        .catch(function (error) {
            console.error('Error generating referral code:', error);
            throw error; // Rethrow to propagate the error
        });
}
