import sys
# Needed for Python to find the util modules
sys.path.insert(0, "src")
sys.path.insert(0, "..")

from sklearn.metrics import accuracy_score, f1_score, confusion_matrix
from sklearn.model_selection import GridSearchCV, KFold, GroupKFold
from sklearn.model_selection import RandomizedSearchCV, train_test_split, cross_val_score, cross_validate
from sklearn.linear_model import LogisticRegression
from sklearn.svm import SVC
from sklearn.ensemble import RandomForestClassifier
from sklearn.discriminant_analysis import LinearDiscriminantAnalysis as LDA
from scipy.spatial.distance import pdist
import plotly.graph_objects as go
import pandas as pd
import numpy as np
import time
import matplotlib.pyplot as plt
import os

import util.m06_model_prep as prep_util
import util.m06_cnn_model as cnn_util
import util.m06_lssvm_model as lssvm_util

default_n_iter = 40
default_cv = GroupKFold(n_splits=4)

class Model:
    def __init__(self, name, sk_model, param_distributions):
        self.name = name
        self.sk_model = sk_model
        self.param_distributions = param_distributions

model_list = [
    Model(
    name="Random Forest Classifier",
    sk_model=RandomForestClassifier(),
    param_distributions={
        "n_estimators": [100, 200],
        "max_depth": [5, 10, None]
    }
    ),
    Model(
        name="Logistic Regression",
        sk_model=LogisticRegression(max_iter=1000),
        param_distributions={
            "C": np.logspace(-3, 2, 6),
            "penalty": ["l2"],
            "solver": ["lbfgs"]
        }
    ),
    Model(
        name="LDA",
        sk_model=LDA(),
        param_distributions={
            "solver": ["svd", "lsqr", "eigen"]

        }
    )
]

def get_model(name):
    return next((model for model in model_list if model.name == name), None)

def combine_cv_search_params(pca_params={}, model_params={}):
    return {f'pca__{key}': value for key, value in pca_params.items()} | \
           {f'model__{key}': value for key, value in model_params.items()}

def evaluate_error_over_param(model, baseline_corr, param_name, param_list, X_train, X_test, y_train, y_test, plot_path="", groups_train=None):
    train_acc_values, test_acc_values, cv_acc_values = [], [], []
    train_f1_values, test_f1_values, cv_f1_values = [], [], []
    print(f"Cross val for {baseline_corr}")
    for param_value in param_list:
        model.set_params(**{param_name: param_value})
        scoring_metrics = ['accuracy', 'f1_weighted']
        cross_val_res = cross_validate(model, X_train, y=y_train, scoring=scoring_metrics, groups=groups_train, cv=default_cv)

        cv_acc = np.mean(cross_val_res['test_accuracy'])
        cv_f1 = np.mean(cross_val_res['test_f1_weighted'])

        model.fit(X_train, y_train)
        train_pred = model.predict(X_train)
        test_pred = model.predict(X_test)

        train_acc = accuracy_score(y_train, train_pred)
        test_acc = accuracy_score(y_test, test_pred)
        train_f1 = f1_score(y_train, train_pred, average='weighted')
        test_f1 = f1_score(y_test, test_pred, average='weighted')

        train_acc_values.append(train_acc)
        test_acc_values.append(test_acc)
        cv_acc_values.append(cv_acc)

        train_f1_values.append(train_f1)
        test_f1_values.append(test_f1)
        cv_f1_values.append(cv_f1)

        print(f"{param_name}={param_value} | CV Acc={cv_acc:.4f}, CV F1={cv_f1:.4f}")

    model_name = type(model).__name__
    create_comparison_plot(plot_path, model_name, baseline_corr, param_name, "accuracy", param_list, train_acc_values, cv_acc_values, test_acc_values)
    create_comparison_plot(plot_path, model_name, baseline_corr, param_name, "f1", param_list, train_f1_values, cv_f1_values, test_f1_values)

def create_comparison_plot(plot_path, model_name, baseline_corr, param_name, metric_name, param_list, train_values, cv_values, test_values):
    fig = go.Figure()
    fig.add_trace(go.Scatter(x=param_list, y=train_values, mode="lines+markers", name="Train"))
    fig.add_trace(go.Scatter(x=param_list, y=cv_values, mode="lines+markers", name="CV"))
    fig.update_layout(xaxis_title=param_name, yaxis_title=metric_name.upper(), plot_bgcolor='white')
    fig.update_xaxes(showgrid=True, gridwidth=0.6, gridcolor='black', griddash='dash')
    fig.update_yaxes(showgrid=True, gridwidth=0.6, gridcolor='black', griddash='dash')
    file_name = f"{model_name}_{param_name}_{metric_name}_{baseline_corr}.png"
    file_path = os.path.join(plot_path, file_name)
    fig.write_image(file_path)

def hyper_param_search(pipeline, model, baseline_corr, X_train, X_test, y_train, y_test, plot_path="", groups_train=None):
    param_grid = combine_cv_search_params(model_params=model.param_distributions)
    print(param_grid)

    cv_search = RandomizedSearchCV(pipeline, param_grid, cv=default_cv, n_iter=default_n_iter, scoring='accuracy')
    start_time = time.time()
    y_train = np.int64(y_train)
    y_test = np.int64(y_test)
    cv_search.fit(X_train, y_train, groups=groups_train)
    training_time = time.time() - start_time

    print("Best Estimator:\n", cv_search.best_estimator_)
    print("Best CV Accuracy:", cv_search.best_score_)

    start_time = time.time()
    y_pred = cv_search.predict(X_test)
    prediction_time = time.time() - start_time

    test_accuracy = accuracy_score(y_test, y_pred)
    test_f1 = f1_score(y_test, y_pred, average='weighted')
    y_train_pred = cv_search.predict(X_train)
    train_accuracy = accuracy_score(y_train, y_train_pred)
    train_f1 = f1_score(y_train, y_train_pred, average='weighted')

    if plot_path:
        file_name = f"{model.name}_{baseline_corr}_confusion_matrix.png"
        file_path = os.path.join(plot_path, file_name)
        cm = confusion_matrix(y_test, y_pred)
        plt.figure(figsize=(6, 5))
        plt.imshow(cm, interpolation='nearest', cmap=plt.cm.Blues)
        plt.title("Confusion Matrix")
        plt.colorbar()
        tick_marks = np.arange(len(np.unique(y_test)))
        plt.xticks(tick_marks, tick_marks)
        plt.yticks(tick_marks, tick_marks)
        plt.xlabel('Predicted')
        plt.ylabel('True')
        plt.tight_layout()
        plt.savefig(file_path)
        plt.clf()

    return {
        "model": model.name,
        "best_params": cv_search.best_params_,
        "training_time": training_time,
        "prediction_time": prediction_time,
        "test_accuracy": test_accuracy,
        "test_f1": test_f1,
        "train_accuracy": train_accuracy,
        "train_f1": train_f1,
        "cv_score": cv_search.best_score_
    }

def median_squared_pairwise_distance(X):
    pairwise_distances = pdist(X, metric='euclidean')
    squared_distances = pairwise_distances ** 2
    return np.median(squared_distances)

def evaluate_cv_split(X_train, y_train, groups_train):
    cv = default_cv
    for i, (train_index, validation_index) in enumerate(cv.split(X_train, groups=groups_train)):
        print(f"Fold {i}:")
        print(f"  Training size={len(train_index)}")
        print(f"  Validation size={len(validation_index)}")
        validation_values = y_train.iloc[validation_index]
        count = validation_values.value_counts().sort_index()
        count.plot(kind='bar', color='skyblue')
        print(count)
        plt.show()
        plt.clf()

